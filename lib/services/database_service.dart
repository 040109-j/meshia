import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/meal.dart';
import '../models/fridge_item.dart';
import '../models/meal_plan.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'kondate.db');
    return openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE liked_meals (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT, type TEXT, mood TEXT, cost INTEGER,
            summary TEXT, ingredients TEXT, steps TEXT,
            cook_time TEXT, restaurant_type TEXT, created_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE fridge_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT UNIQUE,
            is_available INTEGER DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE ingredient_prices (
            name TEXT PRIMARY KEY,
            price INTEGER NOT NULL,
            unit TEXT NOT NULL DEFAULT '',
            is_custom INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE saved_plans (
            id                 INTEGER PRIMARY KEY AUTOINCREMENT,
            title              TEXT,
            budget             INTEGER,
            days               INTEGER,
            total_cost         INTEGER,
            meals_json         TEXT,
            shopping_list_json TEXT,
            created_at         TEXT,
            params_json        TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS fridge_items (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT UNIQUE,
              is_available INTEGER DEFAULT 1
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS ingredient_prices (
              name TEXT PRIMARY KEY,
              price INTEGER NOT NULL,
              unit TEXT NOT NULL DEFAULT '',
              is_custom INTEGER DEFAULT 0
            )
          ''');
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS saved_plans (
              id                 INTEGER PRIMARY KEY AUTOINCREMENT,
              title              TEXT,
              budget             INTEGER,
              days               INTEGER,
              total_cost         INTEGER,
              meals_json         TEXT,
              shopping_list_json TEXT,
              created_at         TEXT
            )
          ''');
        }
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE saved_plans ADD COLUMN params_json TEXT',
          );
        }
      },
    );
  }

  // ── いいね献立 ──────────────────────────
  Future<void> saveLikedMeal(Meal meal) async {
    final database = await db;
    await database.insert('liked_meals', {
      'name': meal.name,
      'type': meal.type,
      'mood': meal.mood,
      'cost': meal.cost,
      'summary': meal.summary,
      'ingredients': jsonEncode(meal.ingredientDetails.map((i) => i.toJson()).toList()),
      'steps': jsonEncode(meal.steps),
      'cook_time': meal.cookTime,
      'restaurant_type': meal.restaurantType,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Meal>> getLikedMeals() async {
    final database = await db;
    final rows = await database.query('liked_meals', orderBy: 'created_at DESC');
    return rows.map((row) {
      final rawIngredients = jsonDecode(row['ingredients'] as String) as List;
      final ingredientDetails = rawIngredients.map((item) {
        if (item is Map<String, dynamic>) return Ingredient.fromJson(item);
        return Ingredient(name: item.toString(), price: 0);
      }).toList();
      return Meal(
        name: row['name'] as String,
        type: row['type'] as String,
        mood: row['mood'] as String,
        cost: row['cost'] as int,
        summary: row['summary'] as String,
        ingredientDetails: ingredientDetails,
        steps: List<String>.from(jsonDecode(row['steps'] as String)),
        cookTime: row['cook_time'] as String,
        restaurantType: row['restaurant_type'] as String,
      );
    }).toList();
  }

  Future<void> deleteLikedMeal(String name) async {
    final database = await db;
    await database.delete('liked_meals', where: 'name = ?', whereArgs: [name]);
  }

  // ── 冷蔵庫 ──────────────────────────────
  Future<void> addFridgeItem(String name) async {
    final database = await db;
    await database.insert(
      'fridge_items',
      {'name': name, 'is_available': 1},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<FridgeItem>> getFridgeItems() async {
    final database = await db;
    final rows = await database.query('fridge_items', orderBy: 'name ASC');
    return rows.map((row) => FridgeItem(
      id: row['id'] as int,
      name: row['name'] as String,
      isAvailable: (row['is_available'] as int) == 1,
    )).toList();
  }

  Future<void> deleteFridgeItem(int id) async {
    final database = await db;
    await database.delete('fridge_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearFridge() async {
    final database = await db;
    await database.delete('fridge_items');
  }

  // ── 保存プラン ─────────────────────────
  Future<void> savePlan(
    MealPlan plan,
    int budget,
    int days,
    String title, {
    required String mealType,
    required List<String> moods,
    required String gender,
    required int people,
  }) async {
    final database = await db;
    await database.insert('saved_plans', {
      'title': title,
      'budget': budget,
      'days': days,
      'total_cost': plan.totalShoppingCost,
      'meals_json': jsonEncode(plan.meals.map((m) => m.toPlanJson()).toList()),
      'shopping_list_json':
          jsonEncode(plan.shoppingList.map((s) => s.toJson()).toList()),
      'created_at': DateTime.now().toIso8601String(),
      'params_json': jsonEncode({
        'meal_type': mealType,
        'moods': moods,
        'gender': gender,
        'people': people,
      }),
    });
  }

  Future<void> saveShoppingList(
    List<Meal> meals,
    List<ShoppingItem> shoppingItems,
    int totalCost,
    String title,
  ) async {
    final database = await db;
    await database.insert('saved_plans', {
      'title': title,
      'budget': totalCost,
      'days': 0,
      'total_cost': totalCost,
      'meals_json': jsonEncode(meals.map((m) => m.toPlanJson()).toList()),
      'shopping_list_json': jsonEncode(shoppingItems.map((s) => s.toJson()).toList()),
      'created_at': DateTime.now().toIso8601String(),
      'params_json': null,
    });
  }

  Future<List<SavedPlan>> getSavedShoppingLists() async {
    final database = await db;
    final rows = await database.query(
      'saved_plans',
      where: 'days = 0',
      orderBy: 'created_at DESC',
    );
    return rows.map((row) => SavedPlan.fromJson(row)).toList();
  }

  Future<List<SavedPlan>> getSavedPlans() async {
    final database = await db;
    final rows = await database.query(
      'saved_plans',
      where: 'days > 0',
      orderBy: 'created_at DESC',
    );
    return rows.map((row) => SavedPlan.fromJson(row)).toList();
  }

  Future<void> deleteSavedPlan(int id) async {
    final database = await db;
    await database.delete('saved_plans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> renameSavedPlan(int id, String title) async {
    final database = await db;
    await database.update(
      'saved_plans',
      {'title': title},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

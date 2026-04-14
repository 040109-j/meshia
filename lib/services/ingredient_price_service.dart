import 'package:sqflite/sqflite.dart';
import '../data/default_ingredient_prices.dart';
import '../models/meal.dart';
import '../models/meal_plan.dart';
import 'database_service.dart';

class IngredientPriceService {
  static final IngredientPriceService _instance = IngredientPriceService._internal();
  factory IngredientPriceService() => _instance;
  IngredientPriceService._internal();

  /// 初回起動時にデフォルト価格をDBへ投入
  Future<void> initializeDefaults() async {
    final database = await DatabaseService().db;
    final existing = await database.query('ingredient_prices', limit: 1);
    if (existing.isNotEmpty) return;

    final batch = database.batch();
    for (final item in kDefaultPrices) {
      batch.insert(
        'ingredient_prices',
        {...item, 'is_custom': 0},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  /// 食材名から価格情報を取得（なければ null）
  Future<Map<String, dynamic>?> getPrice(String name) async {
    final database = await DatabaseService().db;
    final result = await database.query(
      'ingredient_prices',
      where: 'name = ?',
      whereArgs: [name],
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// ユーザーが価格を修正して保存
  Future<void> updatePrice(String name, int price, String unit) async {
    final database = await DatabaseService().db;
    await database.insert(
      'ingredient_prices',
      {'name': name, 'price': price, 'unit': unit, 'is_custom': 1},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Geminiの食材リストにマスタ価格を適用して返す
  Future<List<Ingredient>> applyMasterPrices(List<Ingredient> ingredients) async {
    final result = <Ingredient>[];
    for (final ingredient in ingredients) {
      final master = await getPrice(ingredient.name);
      if (master != null) {
        result.add(ingredient.copyWith(
          price: master['price'] as int,
          unit: master['unit'] as String,
        ));
      } else {
        result.add(ingredient);
      }
    }
    return result;
  }

  /// プランモードの買い物リストにマスタ価格を適用して返す
  Future<List<ShoppingItem>> applyMasterPricesToShoppingList(
      List<ShoppingItem> items) async {
    final result = <ShoppingItem>[];
    for (final item in items) {
      final master = await getPrice(item.name);
      if (master != null) {
        result.add(item.copyWith(
          price: master['price'] as int,
          unit: master['unit'] as String,
        ));
      } else {
        result.add(item);
      }
    }
    return result;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:kondate_app/models/meal.dart';
import 'package:kondate_app/models/meal_plan.dart';

void main() {
  group('Meal.toPlanJson', () {
    test('fromPlanJson(toPlanJson(meal)) round-trip preserves key fields', () {
      final original = Meal(
        name: '豚キムチ炒め',
        type: '自炊',
        mood: 'ガッツリ',
        cost: 300,
        summary: 'ご飯が進む一品',
        ingredientDetails: [
          Ingredient(name: '豚バラ', price: 200),
          Ingredient(name: 'キムチ', price: 100),
        ],
        steps: ['豚バラを炒める', 'キムチを加える'],
        cookTime: '15分',
        day: 2,
        sharedIngredientsNote: '豚バラはDay1と共有',
      );

      final json = original.toPlanJson();
      final restored = Meal.fromPlanJson(json);

      expect(restored.name, original.name);
      expect(restored.type, original.type);
      expect(restored.summary, original.summary);
      expect(restored.steps, original.steps);
      expect(restored.cookTime, original.cookTime);
      expect(restored.day, original.day);
      expect(restored.sharedIngredientsNote, original.sharedIngredientsNote);
      expect(restored.ingredientDetails.map((i) => i.name).toList(),
          ['豚バラ', 'キムチ']);
      // mood/cost/restaurantType は fromPlanJson でデフォルト値になる（仕様）
      expect(restored.mood, '');
      expect(restored.cost, 0);
    });
  });

  group('ShoppingItem.toJson', () {
    test('fromJson(toJson(item)) round-trip preserves all fields', () {
      final original = ShoppingItem(
        name: '豚バラ',
        price: 200,
        unit: '200g',
        usedInDays: [1, 2],
      );

      final json = original.toJson();
      final restored = ShoppingItem.fromJson(json);

      expect(restored.name, original.name);
      expect(restored.price, original.price);
      expect(restored.unit, original.unit);
      expect(restored.usedInDays, original.usedInDays);
    });
  });

  group('MealPlan.toJson', () {
    test('fromJson(toJson(plan)) round-trip preserves meals and shoppingList', () {
      final meal = Meal(
        name: 'テスト料理',
        type: '自炊',
        mood: '',
        cost: 0,
        summary: 'テスト',
        day: 1,
      );
      final item = ShoppingItem(name: '食材A', price: 100, unit: '1個', usedInDays: [1]);
      final original = MealPlan(
        meals: [meal],
        shoppingList: [item],
        totalShoppingCost: 100,
      );

      final json = original.toJson();
      final restored = MealPlan.fromJson(json);

      expect(restored.meals.length, 1);
      expect(restored.meals.first.name, 'テスト料理');
      expect(restored.shoppingList.length, 1);
      expect(restored.shoppingList.first.name, '食材A');
      expect(restored.totalShoppingCost, 100);
    });
  });

  group('SavedPlan.fromJson params_json', () {
    Map<String, dynamic> baseMap() => {
          'id': 1,
          'title': '3日プラン · ¥1000',
          'budget': 2000,
          'days': 3,
          'total_cost': 1000,
          'meals_json': '[]',
          'shopping_list_json': '[]',
          'created_at': '2026-03-27T00:00:00.000',
        };

    test('params_json が存在しない場合、生成条件フィールドはすべて null になる', () {
      final saved = SavedPlan.fromJson(baseMap());
      expect(saved.mealType, isNull);
      expect(saved.moods, isNull);
      expect(saved.gender, isNull);
      expect(saved.people, isNull);
    });

    test('params_json が正常な JSON の場合、生成条件フィールドが正しくパースされる', () {
      final map = baseMap()
        ..['params_json'] =
            '{"meal_type":"自炊","moods":["ガッツリ"],"gender":"男性","people":2}';
      final saved = SavedPlan.fromJson(map);
      expect(saved.mealType, '自炊');
      expect(saved.moods, ['ガッツリ']);
      expect(saved.gender, '男性');
      expect(saved.people, 2);
    });
  });

  group('Meal mealSlot', () {
    test('fromJson で meal_slot が正しくパースされる', () {
      final json = {
        'name': 'パスタ',
        'type': '自炊',
        'mood': '洋食',
        'cost': 500,
        'summary': 'おいしい',
        'ingredients': [],
        'steps': [],
        'time': '20分',
        'day': 0,
        'shared_ingredients_note': '',
        'meal_slot': '昼食',
      };
      final meal = Meal.fromJson(json);
      expect(meal.mealSlot, '昼食');
    });

    test('meal_slot が欠けている場合は空文字になる', () {
      final json = {
        'name': 'カレー',
        'type': '自炊',
        'mood': 'なんでもOK',
        'cost': 600,
        'summary': 'スパイシー',
        'ingredients': [],
        'steps': [],
        'time': '30分',
        'day': 0,
        'shared_ingredients_note': '',
      };
      final meal = Meal.fromJson(json);
      expect(meal.mealSlot, '');
    });
  });
}

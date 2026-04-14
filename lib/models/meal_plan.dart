import 'dart:convert';

import 'meal.dart';

class ShoppingItem {
  final String name;
  final int price;
  final String unit;
  final List<int> usedInDays;

  ShoppingItem({
    required this.name,
    required this.price,
    required this.unit,
    required this.usedInDays,
  });

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        name: json['name'] ?? '',
        price: (json['price'] ?? 0).toInt(),
        unit: json['unit'] ?? '',
        usedInDays: List<int>.from(json['used_in_days'] ?? []),
      );

  ShoppingItem copyWith({String? name, int? price, String? unit, List<int>? usedInDays}) =>
      ShoppingItem(
        name: name ?? this.name,
        price: price ?? this.price,
        unit: unit ?? this.unit,
        usedInDays: usedInDays ?? this.usedInDays,
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'price': price,
    'unit': unit,
    'used_in_days': usedInDays,
  };
}

class MealPlan {
  final List<ShoppingItem> shoppingList;
  final int totalShoppingCost;
  final List<Meal> meals;

  MealPlan({
    required this.shoppingList,
    required this.totalShoppingCost,
    required this.meals,
  });

  factory MealPlan.fromJson(Map<String, dynamic> json) {
    final rawShopping = json['shopping_list'] as List? ?? [];
    final rawMeals = json['meals'] as List? ?? [];

    return MealPlan(
      shoppingList: rawShopping
          .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalShoppingCost: (json['total_shopping_cost'] ?? 0).toInt(),
      meals: rawMeals
          .map((e) => Meal.fromPlanJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'meals': meals.map((m) => m.toPlanJson()).toList(),
    'shopping_list': shoppingList.map((s) => s.toJson()).toList(),
    'total_shopping_cost': totalShoppingCost,
  };
}

class SavedPlan {
  final int id;
  final String title;
  final int budget;
  final int days;
  final int totalCost;
  final MealPlan plan;
  final DateTime createdAt;
  final String? mealType;
  final List<String>? moods;
  final String? gender;
  final int? people;

  SavedPlan({
    required this.id,
    required this.title,
    required this.budget,
    required this.days,
    required this.totalCost,
    required this.plan,
    required this.createdAt,
    this.mealType,
    this.moods,
    this.gender,
    this.people,
  });

  factory SavedPlan.fromJson(Map<String, dynamic> map) {
    final mealsRaw = jsonDecode(map['meals_json'] as String) as List;
    final shoppingRaw = jsonDecode(map['shopping_list_json'] as String) as List;
    final plan = MealPlan(
      meals: mealsRaw
          .map((e) => Meal.fromPlanJson(e as Map<String, dynamic>))
          .toList(),
      shoppingList: shoppingRaw
          .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalShoppingCost: (map['total_cost'] as num).toInt(),
    );

    String? mealType;
    List<String>? moods;
    String? gender;
    int? people;

    final paramsRaw = map['params_json'] as String?;
    if (paramsRaw != null) {
      final params = jsonDecode(paramsRaw) as Map<String, dynamic>;
      mealType = params['meal_type'] as String?;
      moods = (params['moods'] as List?)?.cast<String>();
      gender = params['gender'] as String?;
      people = (params['people'] as num?)?.toInt();
    }

    return SavedPlan(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String,
      budget: (map['budget'] as num).toInt(),
      days: (map['days'] as num).toInt(),
      totalCost: (map['total_cost'] as num).toInt(),
      plan: plan,
      createdAt: DateTime.parse(map['created_at'] as String),
      mealType: mealType,
      moods: moods,
      gender: gender,
      people: people,
    );
  }
}

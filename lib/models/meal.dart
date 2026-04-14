class Ingredient {
  final String name;
  final int price;
  final String unit;

  Ingredient({required this.name, required this.price, this.unit = ''});

  Ingredient copyWith({String? name, int? price, String? unit}) => Ingredient(
    name: name ?? this.name,
    price: price ?? this.price,
    unit: unit ?? this.unit,
  );

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      name: json['name'] ?? '',
      price: (json['price'] ?? 0).toInt(),
      unit: json['unit'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'unit': unit};
}

class Meal {
  final String name;
  final String type;
  final String mood;
  final int cost;
  final String summary;
  final List<Ingredient> ingredientDetails;
  final List<String> steps;
  final String cookTime;
  final String restaurantType;
  final int day;
  final String sharedIngredientsNote;
  final String mealSlot; // "朝食" | "昼食" | "夕食" | ""

  Meal({
    required this.name,
    required this.type,
    required this.mood,
    required this.cost,
    required this.summary,
    this.ingredientDetails = const [],
    this.steps = const [],
    this.cookTime = '',
    this.restaurantType = '',
    this.day = 0,
    this.sharedIngredientsNote = '',
    this.mealSlot = '',
  });

  List<String> get ingredients => ingredientDetails.map((i) => i.name).toList();

  factory Meal.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'] ?? [];
    List<Ingredient> ingredientDetails = [];

    if (rawIngredients is List) {
      for (final item in rawIngredients) {
        if (item is Map<String, dynamic>) {
          ingredientDetails.add(Ingredient.fromJson(item));
        } else if (item is String) {
          ingredientDetails.add(Ingredient(name: item, price: 0));
        }
      }
    }

    return Meal(
      name: json['name'] ?? '',
      type: json['type'] ?? '自炊',
      mood: json['mood'] ?? '',
      cost: (json['cost'] ?? 0).toInt(),
      summary: json['summary'] ?? '',
      ingredientDetails: ingredientDetails,
      steps: List<String>.from(json['steps'] ?? []),
      cookTime: json['time'] ?? '',
      restaurantType: json['restaurant_type'] ?? '',
      day: (json['day'] ?? 0).toInt(),
      sharedIngredientsNote: json['shared_ingredients_note'] ?? '',
      mealSlot: json['meal_slot'] ?? '',
    );
  }

  factory Meal.fromPlanJson(Map<String, dynamic> json) {
    final rawUsed = json['ingredients_used'] ?? [];
    final ingredientDetails = (rawUsed is List)
        ? rawUsed
            .whereType<String>()
            .map((name) => Ingredient(name: name, price: 0))
            .toList()
        : <Ingredient>[];

    // mealSlot はプランモード専用プロンプトでは生成されないため省略（デフォルト '' を使用）
    return Meal(
      name: json['name'] ?? '',
      type: json['type'] ?? '自炊',
      mood: '',
      cost: 0,
      summary: json['summary'] ?? '',
      ingredientDetails: ingredientDetails,
      steps: List<String>.from(json['steps'] ?? []),
      cookTime: json['time'] ?? '',
      day: (json['day'] ?? 0).toInt(),
      sharedIngredientsNote: json['shared_ingredients_note'] ?? '',
    );
  }

  // mealSlot はプランモードでは使用しないため含めない
  Map<String, dynamic> toPlanJson() => {
    'name': name,
    'type': type,
    'summary': summary,
    'steps': steps,
    'time': cookTime,
    'day': day,
    'shared_ingredients_note': sharedIngredientsNote,
    'ingredients_used': ingredientDetails.map((i) => i.name).toList(),
  };
}

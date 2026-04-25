class Nutrition {
  final int calories;   // kcal
  final double protein; // g タンパク質
  final double carbs;   // g 糖質
  final double fat;     // g 脂質
  final double fiber;   // g 食物繊維
  final int sodium;     // mg 食塩相当量（mg）

  Nutrition({
    required this.calories,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.sodium = 0,
  });

  factory Nutrition.fromJson(Map<String, dynamic> json) => Nutrition(
    calories: (json['calories'] ?? 0).toInt(),
    protein: (json['protein'] ?? 0).toDouble(),
    carbs: (json['carbs'] ?? 0).toDouble(),
    fat: (json['fat'] ?? 0).toDouble(),
    fiber: (json['fiber'] ?? 0).toDouble(),
    sodium: (json['sodium'] ?? 0).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'fiber': fiber,
    'sodium': sodium,
  };
}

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
  final Nutrition? nutrition;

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
    this.nutrition,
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
      nutrition: json['nutrition'] != null
          ? Nutrition.fromJson(json['nutrition'])
          : null,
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
      nutrition: json['nutrition'] != null
          ? Nutrition.fromJson(json['nutrition'])
          : null,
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
    if (nutrition != null) 'nutrition': nutrition!.toJson(),
  };
}

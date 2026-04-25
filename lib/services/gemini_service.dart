import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config.dart';
import '../models/meal.dart';
import '../models/meal_plan.dart';
import 'ingredient_price_service.dart';
import 'user_profile_service.dart';

class GeminiService {
  final GenerativeModel _model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: geminiApiKey,
  );

  Future<List<Meal>> getKondate({
    required int budget,
    required List<String> moods,
    required String gender,
    required int people,
    required int count,
    required String mealType,
    bool includeEatingOut = true,
    String? nearbyArea,
    String? keyword,
    List<String> fridgeItems = const [],
  }) async {
    final moodText = moods.join('、');

    final eatOutInstruction = includeEatingOut
        ? nearbyArea != null
            ? '自炊と外食を混ぜて提案してください。外食の提案は「$nearbyArea」周辺で実際にありそうな飲食店・チェーン店のメニューを具体的に提案してください（例：松屋の牛丼、近くのラーメン店など）。'
            : '自炊と外食を混ぜて提案してください。外食は一般的な飲食店やチェーン店のメニューを提案してください。'
        : '自炊のみの献立を提案してください。typeはすべて「自炊」にしてください。';

    final budgetInstruction = budget < 500
        ? '予算が低いため、豆腐・もやし・卵・うどん・パスタなど安価な食材を中心に使うこと。'
        : budget < 1500
            ? '一般的なスーパーの食材（鶏肉・豚肉・季節野菜など）を使った料理を提案すること。'
            : '予算が高めなので、牛肉・魚介・チーズなど少し贅沢な食材を積極的に使うこと。';

    final genderInstruction = gender == '男性'
        ? '男性向けにボリューム重視・がっつり系・炭水化物多めの料理を意識すること。'
        : gender == '女性'
            ? '女性向けに栄養バランス・見た目重視・野菜多め・ヘルシー系の料理を意識すること。'
            : '';

    final keywordInstruction = keyword != null && keyword.isNotEmpty
        ? '【絶対条件】「$keyword」を使った料理・メニューのみを提案すること。キーワードに関係のない料理は絶対に含めないこと。'
        : '';

    final fridgeInstruction = fridgeItems.isNotEmpty
        ? '【冷蔵庫の食材を優先活用】以下の食材を優先的に使った料理を提案すること: ${fridgeItems.join("、")}'
        : '';

    final mealSlotInstruction = _buildMealSlotInstruction(mealType);

    final profile = UserProfileService();
    final avoidFoods = profile.allAvoidFoods;
    final avoidSection = avoidFoods.isNotEmpty
        ? '\n【除外食材・アレルギー】以下の食材を使った料理は絶対に提案しないこと: ${avoidFoods.join("、")}\n'
        : '';
    final cookTimeSection = profile.maxCookMinutes > 0
        ? '\n【調理時間】${profile.maxCookMinutes}分以内で作れる料理のみ提案すること。\n'
        : '';

    final genderSection = genderInstruction.isNotEmpty
        ? '\n【性別への配慮】\n$genderInstruction\n'
        : '';

    final keywordSection = keywordInstruction.isNotEmpty
        ? '\n$keywordInstruction\n'
        : '';

    final fridgeSection = fridgeInstruction.isNotEmpty
        ? '\n$fridgeInstruction\n'
        : '';

    final prompt = '''
あなたは献立提案の専門家です。以下の条件に合う献立を${count}件提案してください。
$eatOutInstruction$keywordSection$fridgeSection$avoidSection$cookTimeSection
【重要: 気分の厳守】
選択された気分（$moodText）は必ず全提案に反映すること。気分に合わない料理は絶対に含めないこと。

【重要: バリエーション】
提案する料理はすべて異なるジャンル・調理法にすること（和食・洋食・中華・アジア系をバランスよく含める）。
同じ食材をメインにした料理を2つ以上含めないこと。
毎回新鮮な提案になるよう、定番料理に偏らず多様な料理を提案すること。

【予算の使い方】
$budgetInstruction$genderSection
$mealSlotInstruction

条件:
- 予算: $budget円
- 気分: $moodText
- 性別: $gender
- 人数: $people人暮らし
- 食事タイプ: $mealType

食材の価格はスーパーで実際に購入する際の1パック・1袋単位の価格にしてください（例：砂糖1kg袋＝200円、鶏むね肉1パック＝300円、卵10個＝200円、醤油1本＝200円）。使用量ではなく購入単位の価格です。

【最重要: 分量の完全記載】以下のルールを絶対に守ること。違反は不可:
1. steps（手順）の各行には、その手順で使う全ての食材・調味料の具体的な分量を必ず記載すること
   - 調味料は必ず「大さじ1」「小さじ1/2」「100ml」「50g」「ひとつまみ(約0.5g)」など定量表記にすること
   - 「適量」「少々」「お好みで」の表記は禁止。必ず数字で表現すること
   - 悪い例: 「醤油を加える」「塩コショウで味を整える」
   - 良い例: 「醤油 大さじ1(15ml)を加える」「塩 小さじ1/4、こしょう 少量(約0.3g)を振る」
2. 手順だけを読めば、他に何も見なくても料理が完成するレベルの詳細さにすること
   - 火加減(弱火/中火/強火)、加熱時間(○分)、具材の切り方(千切り/みじん切り/1cm角 等)も必ず記載
3. ingredients の各食材には、その料理1回分で使う量を amount フィールドに記載すること
   - 例: 「鶏むね肉 200g」「キャベツ 1/4個(約250g)」「卵 2個」

以下のJSON形式のみで回答してください（説明文不要）:
[
  {
    "name": "料理名",
    "type": "自炊",
    "mood": "該当する気分",
    "cost": 費用(整数),
    "summary": "一言で魅力を説明",
    "ingredients": [
      {"name": "食材名", "amount": "この料理1回分の使用量(例: 200g, 1/2本, 大さじ2)", "price": スーパーで購入する際の1パック・1袋単位の価格(整数)},
      {"name": "食材名", "amount": "この料理1回分の使用量", "price": スーパーで購入する際の1パック・1袋単位の価格(整数)}
    ],
    "steps": [
      "手順1(必ず分量・火加減・時間を含む具体的な指示)",
      "手順2(必ず分量・火加減・時間を含む具体的な指示)"
    ],
    "time": "調理時間",
    "day": 0,
    "shared_ingredients_note": "",
    "meal_slot": "朝食 or 昼食 or 夕食 or 空文字",
    "nutrition": {"calories": 500, "protein": 25.3, "carbs": 45.1, "fat": 18.2, "fiber": 3.0, "sodium": 800}
  },
  {
    "name": "店のジャンル・料理名",
    "type": "外食",
    "mood": "該当する気分",
    "cost": 費用(整数),
    "summary": "一言で魅力を説明",
    "ingredients": [],
    "steps": [],
    "time": "",
    "restaurant_type": "ジャンル（ラーメン・定食など）",
    "day": 0,
    "shared_ingredients_note": "",
    "meal_slot": "朝食 or 昼食 or 夕食 or 空文字",
    "nutrition": null
  }
]

nutritionは自炊の場合のみ1人前の推定値を記載してください。外食はnullにしてください。
''';

    final content = [Content.text(prompt)];
    final response = await _model.generateContent(content);
    final text = response.text ?? '[]';

    final jsonStart = text.indexOf('[');
    final jsonEnd = text.lastIndexOf(']') + 1;
    if (jsonStart == -1 || jsonEnd == 0) return [];

    final jsonStr = text.substring(jsonStart, jsonEnd);
    final List<dynamic> jsonList = jsonDecode(jsonStr);
    final meals = jsonList.map((e) => Meal.fromJson(e)).toList();

    final priceService = IngredientPriceService();
    final result = <Meal>[];
    for (final meal in meals) {
      if (meal.type == '自炊' && meal.ingredientDetails.isNotEmpty) {
        final updated = await priceService.applyMasterPrices(meal.ingredientDetails);
        result.add(Meal(
          name: meal.name,
          type: meal.type,
          mood: meal.mood,
          cost: meal.cost,
          summary: meal.summary,
          ingredientDetails: updated,
          steps: meal.steps,
          cookTime: meal.cookTime,
          restaurantType: meal.restaurantType,
          day: meal.day,
          sharedIngredientsNote: meal.sharedIngredientsNote,
          mealSlot: meal.mealSlot,
          nutrition: meal.nutrition,
        ));
      } else {
        result.add(meal);
      }
    }
    return result;
  }

  String _buildMealSlotInstruction(String mealType) {
    if (mealType == '夜飯のみ') return 'meal_slot はすべて "夕食" にすること。';
    if (mealType == '昼食のみ') return 'meal_slot はすべて "昼食" にすること。';
    if (mealType == '朝食のみ') return 'meal_slot はすべて "朝食" にすること。';
    if (mealType == '昼食・夜飯') return 'meal_slot は "昼食" と "夕食" を交互に割り当てること。';
    if (mealType == '朝食・昼食') return 'meal_slot は "朝食" と "昼食" を交互に割り当てること。';
    if (mealType == '3食すべて') return 'meal_slot は "朝食"、"昼食"、"夕食" の順でサイクルさせること。';
    return '';
  }

  Future<MealPlan> getPlan({
    required int shoppingBudget,
    required int days,
    required String mealType,
    required List<String> moods,
    required String gender,
    required int people,
    List<String> fridgeItems = const [],
  }) async {
    final fridgeText = fridgeItems.isNotEmpty
        ? '冷蔵庫にある食材（優先的に活用すること）: ${fridgeItems.join("、")}'
        : '';

    final profile = UserProfileService();
    final avoidFoods = profile.allAvoidFoods;
    final avoidText = avoidFoods.isNotEmpty
        ? '除外食材・アレルギー（絶対に使わないこと）: ${avoidFoods.join("、")}'
        : '';
    final cookTimeText = profile.maxCookMinutes > 0
        ? '調理時間: 1食あたり${profile.maxCookMinutes}分以内'
        : '';

    final prompt = '''
あなたは食材管理と献立計画の専門家です。
スーパーで合計${shoppingBudget}円以内の食材を購入し、$days日間の$mealTypeを作れる献立プランを提案してください。

重要な考え方:
- 「食材を買う」→「それを使った料理を複数作る」という順序で考えること
- 同じ食材（鶏むね肉・キャベツなど）を複数日に使い回し、余りを出さない
- 購入する食材の合計が${shoppingBudget}円を超えないこと
$fridgeText

条件:
${avoidText.isNotEmpty ? '$avoidText\n' : ''}${cookTimeText.isNotEmpty ? '$cookTimeText\n' : ''}- 食材購入予算: ${shoppingBudget}円（合計）
- 日数: $days日
- 食事タイプ: $mealType
- 気分: ${moods.join("、")}
- 性別: $gender
- 人数: ${people}人

食材の価格はスーパーで購入する際の1パック・1袋単位の価格にしてください。

【最重要: 分量の完全記載】以下のルールを絶対に守ること:
1. steps（手順）の各行には、その手順で使う全ての食材・調味料の具体的な分量を必ず記載すること
   - 調味料は必ず定量表記(大さじ1、小さじ1/2、100ml、50g 等)。「適量」「少々」は禁止
   - 火加減・加熱時間・切り方も必ず記載
   - 例: 「フライパンに油 大さじ1を熱し、中火で鶏むね肉200gを両面3分ずつ焼く」
2. ingredients_used には食材名だけでなく、その料理1回分の使用量を含めること
   - 例: "鶏むね肉 150g", "キャベツ 1/4個", "醤油 大さじ1"

以下のJSON形式のみで回答してください（説明文不要）:
{
  "shopping_list": [
    {"name": "食材名", "price": 購入価格(整数), "unit": "購入単位（例:200g・1袋）", "used_in_days": [1, 2]}
  ],
  "total_shopping_cost": 食材合計(整数),
  "meals": [
    {
      "day": 1,
      "name": "料理名",
      "type": "自炊",
      "summary": "一言で魅力を説明",
      "ingredients_used": ["鶏むね肉 150g", "キャベツ 1/4個", "醤油 大さじ1"],
      "steps": [
        "手順1(必ず分量・火加減・時間を含む具体的な指示)",
        "手順2(必ず分量・火加減・時間を含む具体的な指示)"
      ],
      "time": "調理時間",
      "shared_ingredients_note": "鶏むね肉はDay2でも使用",
      "nutrition": {"calories": 500, "protein": 25.3, "carbs": 45.1, "fat": 18.2, "fiber": 3.0, "sodium": 800}
    }
  ]
}

nutritionは1人前の推定値を記載してください。外食の場合は null にしてください。
''';

    final content = [Content.text(prompt)];
    final response = await _model.generateContent(content);
    final text = response.text ?? '{}';

    final jsonStart = text.indexOf('{');
    final jsonEnd = text.lastIndexOf('}') + 1;
    if (jsonStart == -1 || jsonEnd == 0) throw Exception('プランの解析に失敗しました');

    final jsonStr = text.substring(jsonStart, jsonEnd);
    final Map<String, dynamic> jsonMap = jsonDecode(jsonStr);

    final plan = MealPlan.fromJson(jsonMap);
    final priceService = IngredientPriceService();
    final updatedShopping =
        await priceService.applyMasterPricesToShoppingList(plan.shoppingList);

    return MealPlan(
      shoppingList: updatedShopping,
      totalShoppingCost: updatedShopping.fold(0, (s, i) => s + i.price),
      meals: plan.meals,
    );
  }
}

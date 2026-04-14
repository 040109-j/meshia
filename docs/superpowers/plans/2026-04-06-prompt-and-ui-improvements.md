# プロンプト改善・キーワード機能・UI改善 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Geminiプロンプトの精度改善、キーワード入力機能の追加、品数選択UI、食事タイプの視覚的区別を実装する

**Architecture:** Meal モデルに mealSlot フィールドを追加し、GeminiService のプロンプトを改善。InputScreen にキーワード入力欄と品数選択を追加し、SwipeScreen でカードの色分けを行う。

**Tech Stack:** Flutter/Dart, google_generative_ai, shared_preferences

---

## ファイル変更一覧

| ファイル | 変更内容 |
|---------|---------|
| `lib/models/meal.dart` | mealSlot フィールド追加 |
| `lib/services/usage_service.dart` | キーワード用カウンター追加 |
| `lib/services/gemini_service.dart` | プロンプト改善・keyword・count・meal_slot 対応 |
| `lib/screens/input_screen.dart` | キーワード入力欄・品数選択UI |
| `lib/screens/swipe_screen.dart` | count/keyword パラメータ・カード色分け |
| `test/models/meal_serialization_test.dart` | mealSlot のテスト追加 |

---

## Task 1: Meal モデルに mealSlot フィールドを追加

**Files:**
- Modify: `lib/models/meal.dart`
- Modify: `test/models/meal_serialization_test.dart`

- [ ] **Step 1: 失敗するテストを書く**

`test/models/meal_serialization_test.dart` の末尾（最後の `}` の前）に追加:

```dart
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
```

- [ ] **Step 2: テストを実行して失敗を確認**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app
flutter test test/models/meal_serialization_test.dart --name "mealSlot" 2>&1 | tail -20
```

期待: `The getter 'mealSlot' isn't defined` のようなコンパイルエラー

- [ ] **Step 3: Meal モデルに mealSlot を追加**

`lib/models/meal.dart` を以下の内容に置き換え:

```dart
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
```

- [ ] **Step 4: テストを実行してパスを確認**

```bash
flutter test test/models/meal_serialization_test.dart 2>&1 | tail -10
```

期待: `All tests passed`

- [ ] **Step 5: コミット**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app
git add lib/models/meal.dart test/models/meal_serialization_test.dart
git commit -m "feat: add mealSlot field to Meal model"
```

---

## Task 2: UsageService にキーワード用カウンターを追加

**Files:**
- Modify: `lib/services/usage_service.dart`

- [ ] **Step 1: 失敗するテストを書く**

`test/` に新ファイル `test/services/usage_service_test.dart` を作成:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kondate_app/services/usage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UsageService keyword counter', () {
    test('初期状態でキーワード利用可能', () async {
      final service = UsageService();
      expect(await service.canUseKeywordToday(), true);
    });

    test('キーワードを1回使うと利用不可になる', () async {
      final service = UsageService();
      await service.incrementKeyword();
      expect(await service.canUseKeywordToday(), false);
    });

    test('getRemainingKeywordCount は初期状態で1を返す', () async {
      final service = UsageService();
      expect(await service.getRemainingKeywordCount(), 1);
    });

    test('incrementKeyword 後は0を返す', () async {
      final service = UsageService();
      await service.incrementKeyword();
      expect(await service.getRemainingKeywordCount(), 0);
    });
  });
}
```

- [ ] **Step 2: テストを実行して失敗を確認**

```bash
flutter test test/services/usage_service_test.dart 2>&1 | tail -10
```

期待: `canUseKeywordToday` が未定義のコンパイルエラー

- [ ] **Step 3: UsageService にキーワードカウンターを追加**

`lib/services/usage_service.dart` を以下の内容に置き換え:

```dart
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class UsageService {
  static final UsageService _instance = UsageService._internal();
  factory UsageService() => _instance;
  UsageService._internal();

  String _todayKey() {
    final today = DateTime.now().toLocal().toString().substring(0, 10);
    return 'api_calls_$today';
  }

  String _todayKeywordKey() {
    final today = DateTime.now().toLocal().toString().substring(0, 10);
    return 'keyword_calls_$today';
  }

  // ── 通常提案カウンター ──────────────────────────────

  Future<int> getTodayCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_todayKey()) ?? 0;
  }

  Future<bool> canUseToday() async {
    final count = await getTodayCount();
    return count < freeApiCallLimit;
  }

  Future<int> increment() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _todayKey();
    final current = prefs.getInt(key) ?? 0;
    final next = current + 1;
    await prefs.setInt(key, next);
    return next;
  }

  Future<int> getRemainingCount() async {
    final count = await getTodayCount();
    final remaining = freeApiCallLimit - count;
    return remaining < 0 ? 0 : remaining;
  }

  // ── キーワード提案カウンター ────────────────────────

  Future<int> getTodayKeywordCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_todayKeywordKey()) ?? 0;
  }

  Future<bool> canUseKeywordToday() async {
    final count = await getTodayKeywordCount();
    return count < freeKeywordCallLimit;
  }

  Future<int> incrementKeyword() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _todayKeywordKey();
    final current = prefs.getInt(key) ?? 0;
    final next = current + 1;
    await prefs.setInt(key, next);
    return next;
  }

  Future<int> getRemainingKeywordCount() async {
    final count = await getTodayKeywordCount();
    final remaining = freeKeywordCallLimit - count;
    return remaining < 0 ? 0 : remaining;
  }
}
```

- [ ] **Step 4: config.dart に freeKeywordCallLimit を追加**

`lib/config.dart` の末尾に追加:

```dart
const int freeKeywordCallLimit = 1;    // キーワード機能の1日の無料利用回数
```

- [ ] **Step 5: テストを実行してパスを確認**

```bash
flutter test test/services/usage_service_test.dart 2>&1 | tail -10
```

期待: `All tests passed`

- [ ] **Step 6: コミット**

```bash
git add lib/services/usage_service.dart lib/config.dart test/services/usage_service_test.dart
git commit -m "feat: add keyword usage counter to UsageService"
```

---

## Task 3: GeminiService のプロンプト改善

**Files:**
- Modify: `lib/services/gemini_service.dart`

- [ ] **Step 1: getKondate のシグネチャを変更し、プロンプトを改善**

`lib/services/gemini_service.dart` の `getKondate` メソッド全体を以下に置き換え:

```dart
  Future<List<Meal>> getKondate({
    required int budget,
    required List<String> moods,
    required String gender,
    required int people,
    required int count, // 提案する品数（3/5/8/10）
    required String mealType,
    bool includeEatingOut = true,
    String? nearbyArea,
    String? keyword, // キーワード（任意）
  }) async {
    final moodText = moods.join('、');

    // 外食指示
    final eatOutInstruction = includeEatingOut
        ? nearbyArea != null
            ? '自炊と外食を混ぜて提案してください。外食の提案は「$nearbyArea」周辺で実際にありそうな飲食店・チェーン店のメニューを具体的に提案してください（例：松屋の牛丼、近くのラーメン店など）。'
            : '自炊と外食を混ぜて提案してください。外食は一般的な飲食店やチェーン店のメニューを提案してください。'
        : '自炊のみの献立を提案してください。typeはすべて「自炊」にしてください。';

    // 予算帯による食材レベル指示
    final budgetInstruction = budget < 500
        ? '予算が低いため、豆腐・もやし・卵・うどん・パスタなど安価な食材を中心に使うこと。'
        : budget < 1500
            ? '一般的なスーパーの食材（鶏肉・豚肉・季節野菜など）を使った料理を提案すること。'
            : '予算が高めなので、牛肉・魚介・チーズなど少し贅沢な食材を積極的に使うこと。';

    // 性別による指示
    final genderInstruction = gender == '男性'
        ? '男性向けにボリューム重視・がっつり系・炭水化物多めの料理を意識すること。'
        : gender == '女性'
            ? '女性向けに栄養バランス・見た目重視・野菜多め・ヘルシー系の料理を意識すること。'
            : '';

    // キーワード指示
    final keywordInstruction = keyword != null && keyword.isNotEmpty
        ? '【絶対条件】「$keyword」を使った料理・メニューのみを提案すること。キーワードに関係のない料理は絶対に含めないこと。'
        : '';

    // meal_slot 指示
    final mealSlotInstruction = _buildMealSlotInstruction(mealType);

    final prompt = '''
あなたは献立提案の専門家です。以下の条件に合う献立を${count}件提案してください。
$eatOutInstruction
$keywordInstruction

【重要: 気分の厳守】
選択された気分（$moodText）は必ず全提案に反映すること。気分に合わない料理は絶対に含めないこと。

【重要: バリエーション】
提案する料理はすべて異なるジャンル・調理法にすること（和食・洋食・中華・アジア系をバランスよく含める）。
同じ食材をメインにした料理を2つ以上含めないこと。
毎回新鮮な提案になるよう、定番料理に偏らず多様な料理を提案すること。

【予算の使い方】
$budgetInstruction

【性別への配慮】
$genderInstruction

$mealSlotInstruction

条件:
- 予算: $budget円
- 気分: $moodText
- 性別: $gender
- 人数: $people人暮らし
- 食事タイプ: $mealType

食材の価格はスーパーで実際に購入する際の1パック・1袋単位の価格にしてください（例：砂糖1kg袋＝200円、鶏むね肉1パック＝300円、卵10個＝200円、醤油1本＝200円）。使用量ではなく購入単位の価格です。

以下のJSON形式のみで回答してください（説明文不要）:
[
  {
    "name": "料理名",
    "type": "自炊",
    "mood": "該当する気分",
    "cost": 費用(整数),
    "summary": "一言で魅力を説明",
    "ingredients": [
      {"name": "食材名", "price": スーパーで購入する際の1パック・1袋単位の価格(整数)},
      {"name": "食材名", "price": スーパーで購入する際の1パック・1袋単位の価格(整数)}
    ],
    "steps": ["手順1", "手順2"],
    "time": "調理時間",
    "day": 0,
    "shared_ingredients_note": "",
    "meal_slot": "朝食 or 昼食 or 夕食 or 空文字"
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
    "meal_slot": "朝食 or 昼食 or 夕食 or 空文字"
  }
]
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

    // 各自炊メニューの食材にマスタ価格を適用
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
```

- [ ] **Step 2: 不要になった `_mealsPerDay` メソッドを削除**

`gemini_service.dart` から以下のメソッドを削除する（`getKondate` 内で使われなくなるため）:

```dart
  int _mealsPerDay(String mealType) {
    if (mealType == '3食すべて') return 3;
    if (mealType == '昼食・夜飯' || mealType == '朝食・昼食') return 2;
    return 1;
  }
```

- [ ] **Step 4: `flutter analyze` でエラーがないか確認**

```bash
flutter analyze lib/services/gemini_service.dart 2>&1 | tail -15
```

期待: `No issues found` または info のみ

- [ ] **Step 5: コミット**

```bash
git add lib/services/gemini_service.dart
git commit -m "feat: improve gemini prompt - variety/budget/gender/keyword/meal_slot"
```

---

## Task 4: InputScreen の UI 変更

**Files:**
- Modify: `lib/screens/input_screen.dart`

- [ ] **Step 1: 変数と import を更新**

`input_screen.dart` の state 変数部分を以下に変更（`_planDays` をスワイプ用とプラン用に分離、`_keyword` 追加）:

```dart
class _InputScreenState extends State<InputScreen> {
  double _budget = 1000;
  List<String> _selectedMoods = ['なんでもOK'];
  String _gender = '未回答';
  int _people = 1;
  int _swipeCount = 5;        // スワイプモードの品数（3/5/8/10）
  int _planDays = 1;          // プランモードの日数（変更なし）
  String _mealType = '夜飯のみ';
  bool _includeEatingOut = true;
  String _mode = 'swipe';
  bool _isPlanLoading = false;
  String _keyword = '';       // キーワード入力
  final TextEditingController _keywordController = TextEditingController();

  final List<int> _countOptions = [3, 5, 8, 10]; // 品数選択肢
```

また `dispose` メソッドに `_keywordController.dispose();` を追加:

```dart
  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }
```

- [ ] **Step 2: キーワード入力欄をタイトルの直下に追加**

タイトルセクション（`SliverToBoxAdapter` の `Padding`）を以下に置き換え:

```dart
SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(20, 56, 20, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '今日、何食べる？',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '条件を選んで献立を提案',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        // キーワード入力欄
        _buildKeywordField(),
      ],
    ),
  ),
),
```

- [ ] **Step 3: キーワード入力欄ウィジェットを追加**

`_card` メソッドの前に `_buildKeywordField` を追加:

```dart
  Widget _buildKeywordField() {
    final isPremium = SubscriptionService().isPremium;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _keyword.isNotEmpty ? AppColors.primary : AppColors.divider,
          width: _keyword.isNotEmpty ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _keywordController,
              decoration: const InputDecoration(
                hintText: '食材・料理名を入力（例: パスタ、鍋、餃子）任意',
                hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
              onChanged: (v) => setState(() => _keyword = v.trim()),
            ),
          ),
          if (!isPremium && _keyword.isNotEmpty)
            FutureBuilder<int>(
              future: UsageService().getRemainingKeywordCount(),
              builder: (context, snap) {
                final remaining = snap.data ?? 1;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: remaining > 0
                        ? AppColors.primaryLight
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '残り$remaining回',
                    style: TextStyle(
                      fontSize: 11,
                      color: remaining > 0
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          if (_keyword.isNotEmpty)
            GestureDetector(
              onTap: () {
                _keywordController.clear();
                setState(() => _keyword = '');
              },
              child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
```

- [ ] **Step 4: 「何日分？」セクションをスワイプモード用の「何品提案する？」に変更**

「何日分」の `_card(...)` セクション全体を以下に置き換え:

```dart
// スワイプモード: 品数選択 / プランモード: 日数選択
if (_mode == 'swipe')
  _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('何品提案する？'),
        const SizedBox(height: 12),
        Row(
          children: _countOptions.map((c) {
            final isPremiumOnly = c >= 8;
            final isPremium = SubscriptionService().isPremium;
            final locked = isPremiumOnly && !isPremium;
            final selected = _swipeCount == c;
            return Expanded(
              child: GestureDetector(
                onTap: () async {
                  if (locked) {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PaywallScreen(
                          reason: '8品・10品提案はプレミアム限定です。',
                        ),
                      ),
                    );
                    setState(() {});
                  } else {
                    setState(() => _swipeCount = c);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.divider,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$c品',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : locked
                                      ? AppColors.textSecondary.withValues(alpha: 0.4)
                                      : AppColors.textSecondary,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                          if (locked) ...[
                            const SizedBox(height: 2),
                            const Icon(Icons.lock, size: 10, color: AppColors.textSecondary),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ),
  ),
if (_mode == 'plan')
  _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('何日分？'),
        const SizedBox(height: 12),
        Row(
          children: [1, 2, 3, 5, 7].map((d) {
            final isPremiumOnly = d >= 5;
            final isPremium = SubscriptionService().isPremium;
            final locked = isPremiumOnly && !isPremium;
            final selected = _planDays == d;
            return Expanded(
              child: GestureDetector(
                onTap: () async {
                  if (locked) {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PaywallScreen(
                          reason: '5日・7日プランはプレミアム限定です。',
                        ),
                      ),
                    );
                    setState(() {});
                  } else {
                    setState(() => _planDays = d);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.divider,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$d日',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : locked
                                      ? AppColors.textSecondary.withValues(alpha: 0.4)
                                      : AppColors.textSecondary,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                          if (locked) ...[
                            const SizedBox(height: 2),
                            const Icon(Icons.lock, size: 10, color: AppColors.textSecondary),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ),
  ),
```

- [ ] **Step 5: `_onSubmit` のスワイプモードにキーワードチェックと品数を渡す**

`_onSubmit` のスワイプモード分岐を以下に置き換え:

```dart
    if (_mode == 'swipe') {
      // キーワードが入力されている場合、無料ユーザーの使用回数チェック
      if (_keyword.isNotEmpty && !SubscriptionService().isPremium) {
        final canUse = await UsageService().canUseKeywordToday();
        if (!canUse && mounted) {
          final upgraded = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => const PaywallScreen(
                reason: '本日のキーワード機能の無料利用回数（1回）に達しました。\nプレミアムで無制限にご利用いただけます。',
              ),
            ),
          );
          if (!mounted) return;
          if (upgraded != true) return;
        }
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SwipeScreen(
            budget: _budget.toInt(),
            moods: _selectedMoods,
            gender: _gender,
            people: _people,
            count: _swipeCount,
            mealType: _mealType,
            includeEatingOut: _includeEatingOut,
            keyword: _keyword.isNotEmpty ? _keyword : null,
          ),
        ),
      );
      return;
    }
```

- [ ] **Step 6: `flutter analyze` でエラー確認**

```bash
flutter analyze lib/screens/input_screen.dart 2>&1 | tail -15
```

期待: エラーなし（info のみ）

- [ ] **Step 7: コミット**

```bash
git add lib/screens/input_screen.dart
git commit -m "feat: add keyword input and count selector to InputScreen"
```

---

## Task 5: SwipeScreen の更新（新パラメータ・カード色分け）

**Files:**
- Modify: `lib/screens/swipe_screen.dart`

- [ ] **Step 1: SwipeScreen のパラメータを更新**

`SwipeScreen` の widget クラスを以下に変更（`planDays` を `count` に変更、`keyword` 追加）:

```dart
class SwipeScreen extends StatefulWidget {
  final int budget;
  final List<String> moods;
  final String gender;
  final int people;
  final int count;       // 提案品数（3/5/8/10）
  final String mealType;
  final bool includeEatingOut;
  final String? keyword; // キーワード（任意）

  const SwipeScreen({
    super.key,
    required this.budget,
    required this.moods,
    required this.gender,
    required this.people,
    this.count = 5,
    required this.mealType,
    this.includeEatingOut = true,
    this.keyword,
  });

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}
```

- [ ] **Step 2: `_fetchMeals` で新パラメータを GeminiService に渡す**

`_fetchMeals` の `_gemini.getKondate(...)` 呼び出しを以下に変更:

```dart
      final meals = await _gemini.getKondate(
        budget: widget.budget,
        moods: widget.moods,
        gender: widget.gender,
        people: widget.people,
        count: widget.count,
        mealType: widget.mealType,
        includeEatingOut: widget.includeEatingOut,
        nearbyArea: _nearbyArea,
        keyword: widget.keyword,
      );
      // API成功後にカウント
      if (!SubscriptionService().isPremium) {
        await UsageService().increment();
        // キーワードを使用した場合はキーワードカウンターもインクリメント
        if (widget.keyword != null && widget.keyword!.isNotEmpty) {
          await UsageService().incrementKeyword();
        }
      }
```

既存の `await UsageService().increment();` の行を上記で置き換えること。

- [ ] **Step 3: `_buildCard` にmeal_slot の色分けを追加**

`_buildCard` メソッドの先頭部分を以下に変更:

```dart
  Widget _buildCard(Meal meal) {
    final isJapanese = meal.type == '自炊';

    // meal_slot による色分け
    final List<Color> gradientColors;
    if (meal.mealSlot == '朝食') {
      gradientColors = [const Color(0xFFFFB347), const Color(0xFFFFD23F)];
    } else if (meal.mealSlot == '昼食') {
      gradientColors = [const Color(0xFF4A9EFF), const Color(0xFF357ABD)];
    } else if (meal.mealSlot == '夕食') {
      gradientColors = [const Color(0xFF9B8FFF), AppColors.secondary];
    } else {
      // meal_slot なし: 従来の自炊/外食カラー
      gradientColors = isJapanese
          ? [const Color(0xFFFF7A50), AppColors.primary]
          : [const Color(0xFF9B8FFF), AppColors.secondary];
    }
    final cardColor = gradientColors.last;
```

既存の `final cardColor = ...` と `final gradientColors = ...` の2行を上記で置き換えること。

- [ ] **Step 4: カードヘッダーのタグに meal_slot アイコンを追加**

`_buildCard` 内のタグ行 (`_tag(isJapanese ? '🍳 自炊' : '🍜 外食')` の下) に meal_slot タグを追加:

```dart
                  Row(
                    children: [
                      _tag(isJapanese ? '🍳 自炊' : '🍜 外食'),
                      if (meal.mealSlot.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _tag(_mealSlotLabel(meal.mealSlot)),
                      ],
                      if (meal.cookTime.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _tag('⏱ ${meal.cookTime}'),
                      ],
                    ],
                  ),
```

- [ ] **Step 5: `_mealSlotLabel` ヘルパーメソッドを追加**

`_tag` メソッドの前に追加:

```dart
  String _mealSlotLabel(String slot) {
    switch (slot) {
      case '朝食': return '🌅 朝食';
      case '昼食': return '☀️ 昼食';
      case '夕食': return '🌙 夕食';
      default: return slot;
    }
  }
```

- [ ] **Step 6: `flutter analyze` で全体を確認**

```bash
flutter analyze lib/ 2>&1 | tail -20
```

期待: エラーなし

- [ ] **Step 7: コミット**

```bash
git add lib/screens/swipe_screen.dart
git commit -m "feat: add meal_slot color coding and keyword/count params to SwipeScreen"
```

---

## Task 6: 動作確認

- [ ] **Step 1: ビルドして起動**

```bash
flutter run 2>&1 | tail -20
```

- [ ] **Step 2: キーワード機能の確認**
  - キーワード欄に「パスタ」と入力して提案 → すべてパスタ系の料理が出ることを確認
  - キーワードをクリア（×ボタン）して再提案 → 通常モードに戻ることを確認

- [ ] **Step 3: 品数選択の確認**
  - 3品を選択して提案 → 3件のカードが出ることを確認
  - 8品をタップ → ペイウォールが表示されることを確認（無料ユーザーの場合）

- [ ] **Step 4: プロンプト改善の確認**
  - 予算 ¥300 → 安価な食材の料理が出ることを確認
  - 予算 ¥3000 → 牛肉・魚介など贅沢な食材が出ることを確認
  - 気分「和食」→ 和食以外が出ないことを確認

- [ ] **Step 5: meal_slot 色分けの確認**
  - 食事タイプ「昼食・夜飯」で提案 → 青いカード（昼食）とオレンジのカード（夕食）が交互に出ることを確認
  - 食事タイプ「3食すべて」で提案 → 朝食🌅・昼食☀️・夕食🌙 が色分けされることを確認

# プラン名カスタマイズ & 再生成機能 実装プラン

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 保存プランに名前をつけて管理でき、同条件でワンタップ再生成できるようにする。

**Architecture:** `SavedPlan` モデルに生成条件（nullable）を追加し、DB を v4→v5 にマイグレーション。保存時の名前ダイアログ・長押しリネーム・詳細画面の再生成ボタンの3箇所の UI 変更を行う。

**Tech Stack:** Flutter/Dart, sqflite（既存）

---

## Chunk 1: データ層

### Task 1: `SavedPlan` モデルに params フィールドを追加

**Files:**
- Modify: `lib/models/meal_plan.dart`
- Modify: `test/models/meal_serialization_test.dart`

- [ ] **Step 1: テストを追記する**

`test/models/meal_serialization_test.dart` の `main()` 末尾（最後の `});` の直前）に追記:

```dart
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
```

- [ ] **Step 2: テストを実行して FAIL を確認する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app
flutter test test/models/meal_serialization_test.dart
```

Expected: compile error（`SavedPlan` に `mealType` 等が存在しない）

- [ ] **Step 3: `SavedPlan` クラスを更新する**

`lib/models/meal_plan.dart` の `SavedPlan` クラス全体（74〜115行）を以下に置き換える:

```dart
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
```

- [ ] **Step 4: テストを実行して PASS を確認する**

```bash
flutter test test/models/meal_serialization_test.dart
```

Expected: `All tests passed!`（5件すべて）

- [ ] **Step 5: analyze を実行する**

```bash
flutter analyze lib/models/meal_plan.dart
```

Expected: エラーなし

- [ ] **Step 6: コミット**

```bash
git add lib/models/meal_plan.dart test/models/meal_serialization_test.dart
git commit -m "feat: add nullable params fields to SavedPlan for regeneration"
```

---

### Task 2: DB v4→v5 マイグレーション + `savePlan()` 更新 + `renameSavedPlan()` 追加

**Files:**
- Modify: `lib/services/database_service.dart`

テスト: `sqflite_ffi` 未導入のため手動検証。`flutter analyze` でエラーなしを確認。

- [ ] **Step 1: DB バージョンを 4 → 5 に変更する**

`lib/services/database_service.dart` 24行の `version: 4,` を変更:

```dart
version: 5,
```

- [ ] **Step 2: `onCreate` の `saved_plans` DDL に `params_json` カラムを追加する**

`onCreate` ブロック内の `saved_plans` テーブル作成（49〜60行）を以下に置き換える:

```dart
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
```

- [ ] **Step 3: `onUpgrade` に v5 マイグレーションを追加する**

`onUpgrade` ブロック内の `if (oldVersion < 4)` ブロックの直後に追加:

```dart
        if (oldVersion < 5) {
          await db.execute(
            'ALTER TABLE saved_plans ADD COLUMN params_json TEXT',
          );
        }
```

- [ ] **Step 4: `savePlan()` を新しいシグネチャと本体に置き換える**

`lib/services/database_service.dart` の `savePlan` メソッド（176〜189行）を以下に置き換える:

```dart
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
```

- [ ] **Step 5: `renameSavedPlan()` を追加する**

`deleteSavedPlan` メソッドの直後に追加:

```dart
  Future<void> renameSavedPlan(int id, String title) async {
    final database = await db;
    await database.update(
      'saved_plans',
      {'title': title},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
```

- [ ] **Step 6: analyze を実行する**

```bash
flutter analyze lib/services/database_service.dart
```

Expected: エラーなし

- [ ] **Step 7: コミット**

```bash
git add lib/services/database_service.dart
git commit -m "feat: DB v5 migration (params_json), update savePlan, add renameSavedPlan"
```

---

## Chunk 2: UI層

### Task 3: `plan_result_screen.dart` — 保存時の名前入力ダイアログ

**Files:**
- Modify: `lib/screens/plan_result_screen.dart`

- [ ] **Step 1: `dart:async` の import を削除する**

`lib/screens/plan_result_screen.dart` 1行目の以下を削除:

```dart
import 'dart:async';
```

- [ ] **Step 2: `_decidePlan()` を async 版に置き換える**

`lib/screens/plan_result_screen.dart` の `_decidePlan()` メソッド（71〜86行）全体を以下に置き換える:

```dart
  Future<void> _decidePlan() async {
    final autoTitle = '${widget.days}日プラン · ¥${_plan.totalShoppingCost}';
    final title = await showDialog<String?>(
      context: context,
      builder: (ctx) => _buildNameDialog(ctx, autoTitle),
    );
    if (title == null) return; // キャンセル
    final finalTitle = title.trim().isEmpty ? autoTitle : title.trim();
    if (!mounted) return;
    DatabaseService()
        .savePlan(
          _plan,
          widget.budget,
          widget.days,
          finalTitle,
          mealType: widget.mealType,
          moods: widget.moods,
          gender: widget.gender,
          people: widget.people,
        )
        .catchError((_) {});
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShoppingListScreen(
          meals: _plan.meals,
          shoppingList: _plan.shoppingList,
        ),
      ),
    );
  }

  Widget _buildNameDialog(BuildContext ctx, String defaultTitle) {
    final controller = TextEditingController(text: defaultTitle);
    return AlertDialog(
      title: const Text('プランに名前をつける'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.pop(ctx, v),
        decoration: const InputDecoration(hintText: 'プラン名'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('キャンセル'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('保存'),
        ),
      ],
    );
  }
```

- [ ] **Step 3: analyze を実行する**

```bash
flutter analyze lib/screens/plan_result_screen.dart
```

Expected: エラーなし

- [ ] **Step 4: コミット**

```bash
git add lib/screens/plan_result_screen.dart
git commit -m "feat: add plan name dialog on save (async _decidePlan)"
```

---

### Task 4: `saved_plans_screen.dart` — 長押しリネーム

**Files:**
- Modify: `lib/screens/saved_plans_screen.dart`

- [ ] **Step 1: `_buildRenameDialog` メソッドを追加する**

`lib/screens/saved_plans_screen.dart` の `_pillBadge` メソッドの直後（`@override` の直前）に追加:

```dart
  Widget _buildRenameDialog(BuildContext ctx, String currentTitle) {
    final controller = TextEditingController(text: currentTitle);
    return AlertDialog(
      title: const Text('プラン名を変更'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.pop(ctx, v),
        decoration: const InputDecoration(hintText: 'プラン名'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('キャンセル'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('変更'),
        ),
      ],
    );
  }
```

- [ ] **Step 2: `InkWell` に `onLongPress` を追加する**

`lib/screens/saved_plans_screen.dart` の `InkWell` ウィジェット（現在 `onTap:` のみ）に `onLongPress:` を追加する。

変更前（onTap の部分のみ）:
```dart
                          child: InkWell(
                            onTap: () async {
```

変更後:
```dart
                          child: InkWell(
                            onLongPress: () async {
                              final newTitle = await showDialog<String?>(
                                context: context,
                                builder: (ctx) =>
                                    _buildRenameDialog(ctx, plan.title),
                              );
                              if (newTitle == null ||
                                  newTitle.trim().isEmpty) return;
                              await DatabaseService()
                                  .renameSavedPlan(plan.id, newTitle.trim());
                              if (mounted) _loadPlans();
                            },
                            onTap: () async {
```

- [ ] **Step 3: analyze を実行する**

```bash
flutter analyze lib/screens/saved_plans_screen.dart
```

Expected: エラーなし

- [ ] **Step 4: コミット**

```bash
git add lib/screens/saved_plans_screen.dart
git commit -m "feat: long-press to rename saved plan"
```

---

### Task 5: `saved_plan_detail_screen.dart` — 再生成ボタン

**Files:**
- Modify: `lib/screens/saved_plan_detail_screen.dart`

- [ ] **Step 1: import を追加する**

`lib/screens/saved_plan_detail_screen.dart` の import 群の末尾（`import 'shopping_list_screen.dart';` の後）に追加:

```dart
import '../services/gemini_service.dart';
import 'plan_result_screen.dart';
```

- [ ] **Step 2: `_isLoading` フィールドを追加する**

`lib/screens/saved_plan_detail_screen.dart` の `_shoppingListExpanded` フィールドの直後に追加:

```dart
  bool _isLoading = false;
```

- [ ] **Step 3: `_buildBottomButton` を2ボタン構成に置き換える**

`lib/screens/saved_plan_detail_screen.dart` の `_buildBottomButton` メソッド全体を以下に置き換える:

```dart
  Future<void> _regenerate() async {
    setState(() => _isLoading = true);
    try {
      final newPlan = await GeminiService().getPlan(
        shoppingBudget: widget.savedPlan.budget,
        days: widget.savedPlan.days,
        mealType: widget.savedPlan.mealType!,
        moods: widget.savedPlan.moods!,
        gender: widget.savedPlan.gender!,
        people: widget.savedPlan.people!,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlanResultScreen(
            budget: widget.savedPlan.budget,
            days: widget.savedPlan.days,
            mealType: widget.savedPlan.mealType!,
            moods: widget.savedPlan.moods!,
            gender: widget.savedPlan.gender!,
            people: widget.savedPlan.people!,
            initialPlan: newPlan,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('再生成に失敗しました。もう一度お試しください。')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBottomButton(MealPlan plan) {
    final canRegenerate = widget.savedPlan.mealType != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : Row(
              children: [
                if (canRegenerate) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: BorderSide(color: AppColors.divider),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isLoading ? null : _regenerate,
                      child: const Text('再生成', style: TextStyle(fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: canRegenerate ? 2 : 1,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ShoppingListScreen(
                                  meals: plan.meals,
                                  shoppingList: plan.shoppingList,
                                ),
                              ),
                            ),
                    child: const Text(
                      '買い物リストへ →',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
```

- [ ] **Step 4: analyze を実行する**

```bash
flutter analyze lib/screens/saved_plan_detail_screen.dart
```

Expected: エラーなし

- [ ] **Step 5: プロジェクト全体の analyze と全テストを実行する**

```bash
flutter analyze
flutter test
```

Expected: lint 警告は既存のもののみ。`flutter test` は serialization tests 5件すべて PASS。

- [ ] **Step 6: コミット**

```bash
git add lib/screens/saved_plan_detail_screen.dart
git commit -m "feat: add regenerate button to SavedPlanDetailScreen"
```

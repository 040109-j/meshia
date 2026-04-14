# プラン名カスタマイズ & 再生成機能 設計書

## 概要

保存プランに2つの機能を追加する。

1. **プラン名カスタマイズ** — 保存時に名前を入力でき、後からも変更できる
2. **再生成** — 保存プランの詳細画面からワンタップで同条件の新しいプランを生成できる

---

## データ層

### DB マイグレーション v4 → v5

`lib/services/database_service.dart` の `version:` を `4` から `5` に変更する。

`onCreate` の `saved_plans` テーブル DDL に `params_json TEXT` カラムを追加する:

```sql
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
```

`onUpgrade` に `if (oldVersion < 5)` ブロックを追加する:

```dart
if (oldVersion < 5) {
  await db.execute(
    'ALTER TABLE saved_plans ADD COLUMN params_json TEXT',
  );
}
```

既存レコード（v4 以前）は `params_json` が NULL になる。NULL の場合は再生成ボタンを非表示にする。

### `SavedPlan` モデル変更

`lib/models/meal_plan.dart` の `SavedPlan` クラスにフィールドを追加:

```dart
final String? mealType;
final List<String>? moods;
final String? gender;
final int? people;
```

すべて nullable（既存レコードの `params_json` が NULL のため）。

コンストラクタにも追加:

```dart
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
```

`SavedPlan.fromJson()` で `params_json` を null-safe に読み取り、パースする。
sqflite の古い行には `params_json` キー自体が存在しないこともあるため `map['params_json'] as String?` で読む:

```dart
factory SavedPlan.fromJson(Map<String, dynamic> map) {
  // ... 既存のフィールド ...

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
    // ... 既存フィールド ...
    mealType: mealType,
    moods: moods,
    gender: gender,
    people: people,
  );
}
```

`params_json` の JSON 構造:

```json
{
  "meal_type": "自炊",
  "moods": ["ガッツリ", "さっぱり"],
  "gender": "男性",
  "people": 1
}
```

### `DatabaseService` 変更

**`savePlan()` シグネチャ変更:**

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
}) async
```

- `title` を引数として受け取る（呼び出し元で名前入力済み）
- `params_json` に `jsonEncode({'meal_type': mealType, 'moods': moods, 'gender': gender, 'people': people})` を保存

**`renameSavedPlan()` 追加:**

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

---

## 画面変更

### `plan_result_screen.dart`

`_decidePlan()` を `void` から `Future<void>` に変更し、`async` 化する。

**変更後のフロー:**

1. ユーザーが「このプランで決定 ✓」をタップ
2. `_decidePlan()` が `await showDialog<String?>()` で名前入力ダイアログを表示
   - タイトル: "プランに名前をつける"
   - TextField に自動生成タイトル（例: "3日プラン · ¥2500"）をデフォルト表示
   - 「キャンセル」「保存」ボタン
3. 「キャンセル」→ ダイアログを閉じてプラン確認画面に戻る（`Navigator.pop(null)`）
4. 「保存」→ `Navigator.pop(enteredTitle)`
5. `showDialog` が null を返した場合（キャンセル）は何もしない
6. 名前が空の場合は自動生成タイトルを使用
7. `unawaited` を使わず、DB 保存エラーは `.catchError((_) {})` で無視し、即座に `ShoppingListScreen` へ遷移する:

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
      .savePlan(_plan, widget.budget, widget.days, finalTitle,
          mealType: widget.mealType,
          moods: widget.moods,
          gender: widget.gender,
          people: widget.people)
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
```

`dart:async` の `unawaited` import は削除する。DB 保存の fire-and-forget は `.catchError((_) {})` を呼ぶことで unawaited な Future が生じるが、このプロジェクトでは `unawaited_futures` lint は有効でないため警告は出ない。

**`_buildNameDialog` の実装スケルトン:**

`TextEditingController` は関数スコープで1回だけ生成する（`StatefulBuilder` 不要 — ダイアログ内で `setState` を呼ばないため `builder` は1回しか実行されない）:

```dart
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

### `saved_plans_screen.dart`

カードの `InkWell` に `onLongPress` を追加してリネームダイアログを表示する（`GestureDetector` には変更しない — リップルエフェクトを維持するため `InkWell` のまま使う）。

**フロー:**
1. ユーザーがカードを長押し
2. `showDialog<String?>()` でリネームダイアログを表示（`_buildRenameDialog` メソッドとして実装）
   - タイトル: "プラン名を変更"
   - TextField に現在のタイトルをデフォルト表示
   - 「キャンセル」「変更」ボタン
3. 「変更」押下後、`mounted` を確認してから `renameSavedPlan()` を await → `if (mounted) _loadPlans()` でリストを再描画
4. 「キャンセル」→ 何もしない

リネーム後のリスト更新は `_loadPlans()` を使う（`SavedPlan` は immutable で `copyWith` がないため、DB から再取得するのが最もシンプル）。

**`_buildRenameDialog` の実装スケルトン:**

`_buildNameDialog` と同じパターン — 関数スコープで1回だけ生成:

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

**`onLongPress` ハンドラのスケルトン:**

空文字での変更は無視する（現在のタイトルを維持）:

```dart
onLongPress: () async {
  final newTitle = await showDialog<String?>(
    context: context,
    builder: (ctx) => _buildRenameDialog(ctx, plan.title),
  );
  if (newTitle == null || newTitle.trim().isEmpty) return;
  await DatabaseService().renameSavedPlan(plan.id, newTitle.trim());
  if (mounted) _loadPlans();
},
```

### `saved_plan_detail_screen.dart`

以下の import を追加する:

```dart
import '../services/gemini_service.dart';
import 'plan_result_screen.dart';
```

**`_isLoading` フィールドを追加:**

```dart
bool _isLoading = false;
```

**下部ボタンエリアを2ボタン構成に変更:**

`widget.savedPlan.mealType != null` の場合のみ「再生成」ボタンを表示する（既存レコードで params が NULL の場合は非表示）。

```
[再生成（アウトライン）] [買い物リストへ →（プライマリ、flex:2）]
```

**再生成フロー:**
1. 「再生成」タップ → `_isLoading = true`
2. `GeminiService().getPlan()` を `widget.savedPlan` の条件で呼び出し
3. 成功 → `_isLoading = false` → 新しい `PlanResultScreen` へ **`Navigator.push`**（`pushReplacement` は使わない）
   - `PlanResultScreen` に渡すパラメータ: `budget: widget.savedPlan.budget`, `days: widget.savedPlan.days`, `mealType: widget.savedPlan.mealType!`, `moods: widget.savedPlan.moods!`, `gender: widget.savedPlan.gender!`, `people: widget.savedPlan.people!`, `initialPlan: newPlan`
   - バックスタック: `SavedPlansScreen → SavedPlanDetailScreen → PlanResultScreen`
   - ユーザーが「このプランで決定」を押すと `ShoppingListScreen` がさらに積まれる。`ShoppingListScreen` から Back を押すと `PlanResultScreen`（再生成後）に戻り、さらに Back で元の `SavedPlanDetailScreen`（保存済みプラン）に戻れる。意図的な設計。
4. 失敗 → `_isLoading = false` → SnackBar でエラー表示

ローディング中は両ボタンを disabled にする（`onPressed: _isLoading ? null : ...`）。

---

## テスト方針

`test/models/meal_serialization_test.dart` に以下2ケースを追記する:

- `params_json` が NULL の場合: `mealType` 等が null になること
- `params_json` が正常な JSON の場合: 正しくパースされること

DB CRUD・UI ダイアログは手動検証（`sqflite_ffi` 未導入）。

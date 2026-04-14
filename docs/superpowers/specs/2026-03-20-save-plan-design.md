# プラン保存機能 — 設計ドキュメント

**日付**: 2026-03-20
**対象アプリ**: 献立提案アプリ（kondate_app）
**機能**: 生成した複数日プランをローカルに保存し、いつでも見返せるようにする

---

## 1. 背景・目的

現状、`plan_result_screen.dart` で生成されたプラン（Day別料理・買い物リスト・予算）は「このプランで決定 ✓」を押すと `shopping_list_screen` へ遷移するだけで、プラン自体は保存されない。アプリを閉じると二度と参照できない。

**目標**: 「このプランで決定」時に自動保存し、専用タブから過去プランをいつでも参照できるようにする。

---

## 2. 変更しないもの

- ビジネスロジック（API呼び出し・予算計算・利用回数制限）
- 既存の `shopping_list_screen.dart`（保存プラン詳細からも遷移先として利用）
- `liked_screen.dart`（個別いいね献立の管理は独立して継続）

---

## 3. データ層

### 3.1 DBスキーマ追加（`database_service.dart`）

```sql
CREATE TABLE saved_plans (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  title              TEXT,     -- 自動生成例: "3日プラン · ¥2,400"
  budget             INTEGER,  -- 設定予算（input_screen の値）
  days               INTEGER,  -- 日数
  total_cost         INTEGER,  -- plan.totalShoppingCost の値
  meals_json         TEXT,     -- JSON: List<Meal> (Meal.toPlanJson() を使用)
  shopping_list_json TEXT,     -- JSON: List<ShoppingItem> (ShoppingItem.toJson() を使用)
  created_at         TEXT      -- ISO8601
)
```

DBバージョンを 3 → 4 に上げる。以下の両方に `saved_plans` テーブルの作成を追加する:
- **`onUpgrade`** の `if (oldVersion < 4)` ブロック（既存ユーザーのマイグレーション）
- **`onCreate`** ブロック（新規インストール時に v4 から始まるユーザー向け）

### 3.2 追加メソッド（`database_service.dart`）

| メソッド | シグネチャ | 説明 |
|---------|-----------|------|
| `savePlan` | `Future<void> savePlan(MealPlan plan, int budget, int days)` | プランをDBに保存。title は以下のルールで自動生成 |
| `getSavedPlans` | `Future<List<SavedPlan>> getSavedPlans()` | 保存済み一覧を `created_at DESC` で取得 |
| `deleteSavedPlan` | `Future<void> deleteSavedPlan(int id)` | id 指定で削除 |

**`savePlan` のタイトル自動生成ルール**:
```
title = '${days}日プラン · ¥${plan.totalShoppingCost}'
```
例: days=3, totalShoppingCost=2400 → `"3日プラン · ¥2400"`

**`total_cost` の出所**: `plan.totalShoppingCost`（`MealPlan` クラスのフィールド）をそのまま保存する。

**`savePlan` の実装イメージ**:
```dart
Future<void> savePlan(MealPlan plan, int budget, int days) async {
  final database = await db;
  final title = '${days}日プラン · ¥${plan.totalShoppingCost}';
  await database.insert('saved_plans', {
    'title': title,
    'budget': budget,
    'days': days,
    'total_cost': plan.totalShoppingCost,
    'meals_json': jsonEncode(plan.meals.map((m) => m.toPlanJson()).toList()),
    'shopping_list_json': jsonEncode(plan.shoppingList.map((s) => s.toJson()).toList()),
    'created_at': DateTime.now().toIso8601String(),
  });
}
```

`MealPlan.toJson()` は `savePlan` では使用しない（`meals_json` と `shopping_list_json` を個別にエンコードする）。`MealPlan.toJson()` はラウンドトリップテストや将来のエクスポート用のユーティリティとして定義する。

**`getSavedPlans` の実装イメージ**:
```dart
Future<List<SavedPlan>> getSavedPlans() async {
  final database = await db;
  final rows = await database.query('saved_plans', orderBy: 'created_at DESC');
  return rows.map((row) => SavedPlan.fromJson(row)).toList();
}
```

### 3.3 新モデル: `SavedPlan`（`meal_plan.dart` に追記）

既存の `MealPlan` コンストラクタ（変更なし、参照用）:
```dart
MealPlan({
  required this.shoppingList,   // List<ShoppingItem>
  required this.totalShoppingCost,  // int
  required this.meals,          // List<Meal>
});
```

```dart
class SavedPlan {
  final int id;
  final String title;
  final int budget;
  final int days;
  final int totalCost;
  final MealPlan plan;   // meals + shoppingList を復元したもの
  final DateTime createdAt;

  SavedPlan({
    required this.id,
    required this.title,
    required this.budget,
    required this.days,
    required this.totalCost,
    required this.plan,
    required this.createdAt,
  });

  factory SavedPlan.fromJson(Map<String, dynamic> map) {
    // DB の各カラムから復元する
    // meals_json → jsonDecode → List → Meal.fromPlanJson()
    // shopping_list_json → jsonDecode → List → ShoppingItem.fromJson()
    // total_shopping_cost は total_cost カラムの値を使う
    final mealsRaw = jsonDecode(map['meals_json'] as String) as List;
    final shoppingRaw = jsonDecode(map['shopping_list_json'] as String) as List;
    final plan = MealPlan(
      meals: mealsRaw.map((e) => Meal.fromPlanJson(e as Map<String, dynamic>)).toList(),
      shoppingList: shoppingRaw.map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>)).toList(),
      totalShoppingCost: map['total_cost'] as int,
    );
    return SavedPlan(
      id: map['id'] as int,
      title: map['title'] as String,
      budget: map['budget'] as int,
      days: map['days'] as int,
      totalCost: map['total_cost'] as int,
      plan: plan,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
```

### 3.4 シリアライズ追加

**既存メソッド（変更不要、参照用）**:
- `Meal.fromPlanJson(Map<String,dynamic>)` — `lib/models/meal.dart` に存在（キー: `name`, `type`, `summary`, `steps`, `time`, `day`, `shared_ingredients_note`, `ingredients_used`）
- `ShoppingItem.fromJson(Map<String,dynamic>)` — `lib/models/meal_plan.dart` に存在（キー: `name`, `price`, `unit`, `used_in_days`）
- `MealPlan.fromJson(Map<String,dynamic>)` — `lib/models/meal_plan.dart` に存在（キー: `meals`, `shopping_list`, `total_shopping_cost`）

**新規作成するメソッド**:

**1. `Meal.toPlanJson()`** (`lib/models/meal.dart` に追加) — `Meal.fromPlanJson()` と対になるシリアライザ。キーは完全一致させること:

```dart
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
```

**注意**: `mood`・`cost`・`restaurantType` はプラン表示に不要なため意図的に省略する。`Meal.fromPlanJson()` でもこれらはデフォルト値になる（`mood: ''`, `cost: 0`, `restaurantType: ''`）。保存プランの詳細画面ではこれらのフィールドを使用しないため問題ない。

**2. `ShoppingItem.toJson()`** (`lib/models/meal_plan.dart` に追加) — `ShoppingItem.fromJson()` と対になるシリアライザ。キーは完全一致させること:

```dart
Map<String, dynamic> toJson() => {
  'name': name,
  'price': price,
  'unit': unit,
  'used_in_days': usedInDays,
};
```

**3. `MealPlan.toJson()`** (`lib/models/meal_plan.dart` に追加) — `MealPlan.fromJson()` と対になるシリアライザ。キーは完全一致させること:

```dart
Map<String, dynamic> toJson() => {
  'meals': meals.map((m) => m.toPlanJson()).toList(),
  'shopping_list': shoppingList.map((s) => s.toJson()).toList(),
  'total_shopping_cost': totalShoppingCost,
};
```

---

## 4. 画面構成

### 4.1 `plan_result_screen.dart`（変更: 1箇所のみ）

`_decidePlan()` メソッド内、`Navigator.push` の直前に以下を追加（fire-and-forget: エラーを握りつぶし、ナビゲーションを妨げない）：

```dart
unawaited(
  DatabaseService().savePlan(_plan, widget.budget, widget.days)
      .catchError((_) {}),
);
```

`unawaited` は `dart:async` からインポート。エラーが起きてもユーザーには通知せず、ナビゲーションはそのまま続行する。

**`widget.budget` と `widget.days`**: `PlanResultScreen` の既存コンストラクタパラメータ（`required int budget`, `required int days`）として存在する。`_decidePlan()` から直接参照可能。

**重複保存について**: 「このプランで決定」を複数回タップした場合、その都度 `saved_plans` に新規行が追加される。これは仕様として許容する（重複防止ロジック不要）。

### 4.2 `saved_plans_screen.dart`（新規作成）

**役割**: 保存済みプランの一覧表示

- `initState` で `DatabaseService().getSavedPlans()` を呼び出し、結果を `List<SavedPlan> _plans` に格納
- **画面復帰時のデータ再取得**: `didChangeDependencies` ではなく、`Navigator.push` で詳細画面から戻ってきたときにリストを再取得する。`ListView` の各アイテムタップ時に `await Navigator.push(...)` した後、`_loadPlans()` を再度呼び出すこと
- `ListView` でプランカードを表示
  - カード内容: タイトル・保存日・合計金額
  - 保存日フォーマット: `${createdAt.month}/${createdAt.day} ${createdAt.hour.toString().padLeft(2,'0')}:${createdAt.minute.toString().padLeft(2,'0')}` （`intl` パッケージ不使用・標準 `DateTime` のみで実装）
  - タップ → `SavedPlanDetailScreen(savedPlan: plan)` へ push
  - 左スワイプ → `Dismissible` で削除（確認ダイアログなし）: `deleteSavedPlan(plan.id)` を呼び出し、その後 `setState(() => _plans.removeWhere((p) => p.id == plan.id))` でリスト更新
- 空の場合: 「まだ保存されたプランはありません」メッセージ（中央配置）
- スタイル: `liked_screen` のカードデザインに準拠（角丸20px・`BoxShadow(color: Color(0x1AFF4D2D), blurRadius: 24, offset: Offset(0, 4))`）

### 4.3 `saved_plan_detail_screen.dart`（新規作成）

**コンストラクタ**:
```dart
class SavedPlanDetailScreen extends StatefulWidget {
  final SavedPlan savedPlan;
  const SavedPlanDetailScreen({super.key, required this.savedPlan});
}
```

**役割**: 保存済みプランの読み取り専用詳細表示

- `PlanResultScreen` のUIをベースに実装。買い物リストの折りたたみ状態（`_shoppingListExpanded`）を管理するため `StatefulWidget` を使用
- 表示要素:
  - 予算バー: `savedPlan.budget` vs `savedPlan.totalCost`
  - 買い物リスト折りたたみセクション: `savedPlan.plan.shoppingList`
  - Day別料理カード: `savedPlan.plan.meals`
- 下部ボタン: 「買い物リストへ →」1つのみ
  - `ShoppingListScreen(meals: savedPlan.plan.meals, shoppingList: savedPlan.plan.shoppingList)` へ遷移
  - 既存の `ShoppingListScreen` コンストラクタ（変更なし）: `ShoppingListScreen({super.key, required List<Meal> meals, List<ShoppingItem>? shoppingList})`
- 「別のプランを提案」ボタン・再生成機能なし（読み取り専用）
- AppBar タイトル: `savedPlan.title`（例: "3日プラン · ¥2400"）

### 4.4 `main.dart`（BottomNav 変更）

タブ構成を3 → 4に変更:

| インデックス | ラベル | activeIcon | inactiveIcon | 画面 |
|-------------|-------|------------|--------------|------|
| 0 | ホーム | `Icons.home_rounded` | `Icons.home_outlined` | InputScreen |
| 1 | いいね | `Icons.favorite_rounded` | `Icons.favorite_border_rounded` | LikedScreen |
| 2 | 保存プラン | `Icons.bookmark_rounded` | `Icons.bookmark_border_rounded` | SavedPlansScreen（新規） |
| 3 | 冷蔵庫 | `Icons.kitchen_rounded` | `Icons.kitchen_outlined` | FridgeScreen |

**注意**: 既存タブ（ホーム・いいね・冷蔵庫）のアイコンとラベルは変更しない。「保存プラン」タブを index 2 に挿入し、冷蔵庫を index 3 にシフトする。

`_pages` リストと `_navItem` の呼び出しを1件ずつ追加。既存の BottomNav 実装はタブインデックスをハードコードせず `_currentIndex == index` の動的比較のみ使用しているため、新タブ追加後もこのパターンを維持すること。

---

## 5. ファイル影響範囲

| ファイル | 変更種別 | 内容 |
|---------|---------|------|
| `lib/services/database_service.dart` | 変更 | saved_plans テーブル追加（onCreate/onUpgrade両方）・DB v4・CRUD メソッド追加 |
| `lib/models/meal.dart` | 変更 | `Meal.toPlanJson()` 追加 |
| `lib/models/meal_plan.dart` | 変更 | `SavedPlan` クラス追加・`MealPlan.toJson()`・`ShoppingItem.toJson()` 追加 |
| `lib/screens/plan_result_screen.dart` | 変更（小） | `_decidePlan()` に fire-and-forget savePlan 追加 |
| `lib/screens/saved_plans_screen.dart` | 新規作成 | 保存済みプラン一覧 |
| `lib/screens/saved_plan_detail_screen.dart` | 新規作成 | 保存済みプラン詳細（読み取り専用） |
| `lib/main.dart` | 変更（小） | BottomNav に保存プランタブ追加（index 2、冷蔵庫を3にシフト） |


---

## 6. 実装優先順位

1. `meal.dart` — `Meal.toPlanJson()` 追加
2. `meal_plan.dart` — `ShoppingItem.toJson()`・`MealPlan.toJson()`・`SavedPlan` クラス追加
3. `database_service.dart` — テーブル追加・CRUD
4. `plan_result_screen.dart` — 自動保存トリガー
5. `saved_plans_screen.dart` — 一覧画面
6. `saved_plan_detail_screen.dart` — 詳細画面
7. `main.dart` — BottomNav タブ追加

---

## 7. 成功基準

- 「このプランで決定」タップ後、プランが `saved_plans` テーブルに保存される
- BottomNav「保存プラン」タブから一覧が表示される
- 一覧の各プランをタップすると詳細（予算バー・買い物リスト・Day別料理）が表示される
- 一覧で左スワイプするとプランが削除される（表示からも即時消える）
- `flutter analyze` でエラーゼロ

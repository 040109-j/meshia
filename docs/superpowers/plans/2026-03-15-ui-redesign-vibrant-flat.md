# UI Redesign: Vibrant Flat Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 献立提案アプリのUIをVibrant Flatスタイルへ刷新し、全画面で色・スタイルを統一する。

**Architecture:** AppColorsを更新して新パレットを確立し、全画面がその参照を使うよう統一する。BottomNavにピル型アクティブ表示を追加し、input_screenにヒーローテキストを導入する。ビジネスロジック・データ層は一切変更しない。

**Tech Stack:** Flutter (Dart), Material 3, system font (San Francisco/iOS)

**Spec:** `docs/superpowers/specs/2026-03-15-ui-redesign-vibrant-flat-design.md`

---

## Chunk 1: AppColors 更新 + BottomNav + 色統一（swipe/liked/recipe）

### Task 1: AppColors 更新（main.dart）

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: AppColors の全定数を新パレットに置き換える**

`lib/main.dart` の `AppColors` クラスを以下に置き換える：

```dart
class AppColors {
  static const primary        = Color(0xFFFF4D2D);
  static const primaryLight   = Color(0xFFFFEDE8);
  static const accent         = Color(0xFFFFD23F);
  static const secondary      = Color(0xFF6C63FF);
  static const secondaryLight = Color(0xFFEEEDFF);
  static const background     = Color(0xFFFFF8F0);
  static const surface        = Color(0xFFFFFFFF);
  static const textPrimary    = Color(0xFF1A1A1A);
  static const textSecondary  = Color(0xFF6B6B6B);
  static const divider        = Color(0xFFEEEEEE);
  static const success        = Color(0xFF22C55E);
  static const danger         = Color(0xFFFF3B30);
}
```

- [ ] **Step 2: 解析を実行して問題がないか確認する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/main.dart
```

期待される出力: エラーなし（info のみ許容）

- [ ] **Step 3: コミットする**

```bash
git add lib/main.dart
git commit -m "style: update AppColors to Vibrant Flat palette"
```

---

### Task 2: BottomNavigation にピル型アクティブ表示を追加（main.dart）

**Files:**
- Modify: `lib/main.dart`（`_navItem` メソッド）

- [ ] **Step 1: `_navItem` メソッドをピル型デザインに変更する**

`lib/main.dart` の `_navItem` メソッドを以下に置き換える：

```dart
Widget _navItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
  final isActive = _currentIndex == index;
  return Expanded(
    child: GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              isActive ? activeIcon : inactiveIcon,
              color: isActive ? Colors.white : AppColors.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
```

また `_MainShellState.build` 内の `SizedBox(height: 56)` を `SizedBox(height: 60)` に変更する。

- [ ] **Step 2: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/main.dart
```

期待される出力: エラーなし

- [ ] **Step 3: コミットする**

```bash
git add lib/main.dart
git commit -m "style: add pill-shaped active indicator to BottomNav"
```

---

### Task 3: swipe_screen.dart の色ハードコードを解消

**Files:**
- Modify: `lib/screens/swipe_screen.dart`

変更箇所:
1. `backgroundColor: const Color(0xFFFFF8F0)` → `backgroundColor: AppColors.background`（Scaffold）
2. `backgroundColor: const Color(0xFFFF8C42)` → `backgroundColor: Colors.transparent`（AppBar）
3. `foregroundColor: Colors.white` → `foregroundColor: AppColors.textPrimary`（AppBar 本体）
4. AppBar `actions` の `TextButton.icon` の icon/label `color: Colors.white` → `color: AppColors.textPrimary`（`foregroundColor` は TextButton.icon に伝播しないため Step 4 で明示指定）
5. カードグラデーション（`_buildCard` 内）の `const Color(0xFFFF8A50)` → `const Color(0xFFFF7A50)`、`AppColors.primary` はそのまま

- [ ] **Step 1: Scaffold の backgroundColor を修正する**

```dart
// 変更前
backgroundColor: const Color(0xFFFFF8F0),
// 変更後
backgroundColor: AppColors.background,
```

- [ ] **Step 2: AppBar の色を修正する**

```dart
// 変更前
backgroundColor: const Color(0xFFFF8C42),
foregroundColor: Colors.white,
// 変更後
backgroundColor: Colors.transparent,
foregroundColor: AppColors.textPrimary,
```

- [ ] **Step 3: 既存のグラデーション開始色を確認してから更新する**

まず現在の値を確認する（`0xFFFF8A50` であることを確認）：

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && grep -n "Color(0x" lib/screens/swipe_screen.dart
```

出力に `0xFFFF8A50`（line 288付近）が含まれていることを確認する。**もし出力に `0xFFFF8A50` が存在しない場合は、そこで作業を停止し、実際の値を報告すること。以下の置換手順に進んではいけない。** 確認できた場合のみ、`_buildCard` 内の `gradientColors` の self-cooking 用の `const Color(0xFFFF8A50)` を `const Color(0xFFFF7A50)` に変更する（primary に合わせたトーン調整）:

```dart
// 変更前
final gradientColors = isJapanese
    ? [const Color(0xFFFF8A50), AppColors.primary]
    : [const Color(0xFF9B8FFF), AppColors.secondary];
// 変更後
final gradientColors = isJapanese
    ? [const Color(0xFFFF7A50), AppColors.primary]
    : [const Color(0xFF9B8FFF), AppColors.secondary];
```

- [ ] **Step 4: AppBar アクションボタンのハードコード white を修正する**

`AppBar` の `actions` 内の `TextButton.icon` には `foregroundColor` が効かないため、明示的に色指定されている（lines 170–174）。これを AppColors 参照に変更する：

```dart
// 変更前
icon: const Icon(Icons.favorite, color: Colors.white, size: 18),
label: Text(
  '${_likedMeals.length}件',
  style: const TextStyle(color: Colors.white),
),
// 変更後
icon: const Icon(Icons.favorite, color: AppColors.textPrimary, size: 18),
label: Text(
  '${_likedMeals.length}件',
  style: const TextStyle(color: AppColors.textPrimary),
),
```

- [ ] **Step 5: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/swipe_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 6: コミットする**

```bash
git add lib/screens/swipe_screen.dart
git commit -m "style: unify swipe_screen colors with AppColors"
```

---

### Task 4: liked_screen.dart の AppBar と色を統一

**Files:**
- Modify: `lib/screens/liked_screen.dart`

- [ ] **Step 1: Scaffold の backgroundColor を修正する**

```dart
// 変更前
backgroundColor: const Color(0xFFFFF8F0),
// 変更後
backgroundColor: AppColors.background,
```

- [ ] **Step 2: AppBar の色を修正する**

```dart
// 変更前
backgroundColor: const Color(0xFFFF8C42),
foregroundColor: Colors.white,
// 変更後
backgroundColor: Colors.transparent,
foregroundColor: AppColors.textPrimary,
```

- [ ] **Step 3: リストアイテムをカード化する**

現在の `liked_screen.dart` のリストアイテム（`ListView.builder` の `itemBuilder` 内）を以下のようにラップする。現在の `Dismissible` の `child` である `ListTile` を `Container` でラップし、カードスタイルを適用する：

```dart
// Dismissible の margin と decoration を変更
// 変更前: background の Container の margin
margin: const EdgeInsets.only(bottom: 12),
// 変更後（Dismissible の外側のカード Container に適用）
```

具体的には、`Dismissible` を以下の `Container` でラップする：

```dart
Container(
  margin: const EdgeInsets.only(bottom: 10),
  decoration: BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: const Color(0x1AFF4D2D),
        blurRadius: 24,
        offset: const Offset(0, 4),
      ),
    ],
  ),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Dismissible(...),  // 既存のDismissible
  ),
)
```

- [ ] **Step 4: 自炊／外食タグをピル型チップに変更する**

リストアイテム内の自炊・外食ラベル表示部分（`meal.type == '自炊'` の分岐）を以下のピル型チップに変更する：

```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  decoration: BoxDecoration(
    color: isJapanese ? AppColors.primaryLight : AppColors.secondaryLight,
    borderRadius: BorderRadius.circular(100),
  ),
  child: Text(
    isJapanese ? '🍳 自炊' : '🍜 外食',
    style: TextStyle(
      color: isJapanese ? AppColors.primary : AppColors.secondary,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  ),
),
```

- [ ] **Step 5: リストアイテム内の残りのハードコード色を AppColors に置換する**

リストアイテムの各部に残っている以下の色を置換する：

| 対象 | 変更前 | 変更後 |
|------|--------|--------|
| 自炊アイコン背景（leading Container） | `Color(0xFFFFF0E6)` | `AppColors.primaryLight` |
| 外食アイコン背景（leading Container） | `Color(0xFFE6EEFF)` | `AppColors.secondaryLight` |
| 自炊アイコン色（Icon） | `Color(0xFFFF8C42)` | `AppColors.primary` |
| 外食アイコン色（Icon） | `Color(0xFF5B8CFF)` | `AppColors.secondary` |
| 費用テキスト色 | `Color(0xFFFF8C42)` | `AppColors.primary` |
| 下部ボタン背景 | `Color(0xFFFF8C42)` | `AppColors.primary` |
| ローディングインジケーター | `Color(0xFFFF8C42)` | `AppColors.primary` |

また、下部ボタンの `borderRadius: BorderRadius.circular(16)` を `BorderRadius.circular(100)` に変更する（ピル型）。

- [ ] **Step 6: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/liked_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 7: コミットする**

```bash
git add lib/screens/liked_screen.dart
git commit -m "style: unify liked_screen AppBar, add card layout and pill tags"
```

---

### Task 5: recipe_detail_screen.dart のハードコード色を解消

**Files:**
- Modify: `lib/screens/recipe_detail_screen.dart`

以下の全置換を行う（`replace_all` で一括置換）:

| 対象 | 変更前 | 変更後 |
|------|--------|--------|
| Scaffold背景 | `const Color(0xFFFFF8F0)` | `AppColors.background` |
| SliverAppBar背景（line 73付近） | `const Color(0xFFFF8C42)` | `AppColors.primary` |
| FlexibleSpaceBar背景Container（line 89付近） | `const Color(0xFFFF8C42)` | `AppColors.primary` |
| `_infoChip` 費用の色引数（line 102付近） | `const Color(0xFFFF8C42)` | `AppColors.primary` |
| 食材リストのドット（line 130付近） | `Color(0xFFFF8C42)` | `AppColors.primary` |
| 作り方ステップ番号の円（line 154付近） | `Color(0xFFFF8C42)` | `AppColors.primary` |
| サマリーテキスト色 | `Color(0xFF555555)` | `AppColors.textSecondary` |
| `_infoChip` 調理時間の色引数 | `const Color(0xFF5B8CFF)` | `AppColors.secondary` |
| `_sectionTitle` の文字色 | `Color(0xFF333333)` | `AppColors.textPrimary` |

`Color(0xFFFF8C42)` は合計 **5箇所**存在する。全出現を置換すること。

- [ ] **Step 1: 全ハードコード色を AppColors に置換する**

上記マッピングに従い `recipe_detail_screen.dart` 内の全ハードコード色を置換する。

- [ ] **Step 2: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/recipe_detail_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 3: ハードコード色が残っていないことを確認する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && grep -n "Color(0x" lib/screens/recipe_detail_screen.dart
```

期待される出力: 一致なし（空）

- [ ] **Step 4: コミットする**

```bash
git add lib/screens/recipe_detail_screen.dart
git commit -m "style: replace hardcoded colors with AppColors in recipe_detail_screen"
```

---

## Chunk 2: input_screen + shopping_list + plan_result + 最終監査

### Task 6: input_screen.dart のヒーローテキスト追加とボタン改善

**Files:**
- Modify: `lib/screens/input_screen.dart`

- [ ] **Step 1: SliverAppBar をヒーローテキストに置き換える**

`SliverAppBar(...)` ウィジェットを以下の `SliverToBoxAdapter` に置き換える：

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
      ],
    ),
  ),
),
```

- [ ] **Step 2: カードの角丸を 16px → 20px に変更する**

`_card` メソッド内の `borderRadius: BorderRadius.circular(16)` を `BorderRadius.circular(20)` に変更する。

- [ ] **Step 3: 提案ボタンをピル型に変更する**

提案ボタンの `borderRadius: BorderRadius.circular(16)` を `BorderRadius.circular(100)` に変更する（ピル型）。

- [ ] **Step 4: 気分チップの高さと未選択背景色を修正する**

気分チップ（`AnimatedContainer`、line 180付近）に `constraints` を追加し、未選択時の背景を `AppColors.surface` に変更する：

```dart
// 変更前
AnimatedContainer(
  duration: const Duration(milliseconds: 150),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  decoration: BoxDecoration(
    color: selected ? AppColors.primary : AppColors.background,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(
      color: selected ? AppColors.primary : AppColors.divider,
    ),
  ),
// 変更後
AnimatedContainer(
  duration: const Duration(milliseconds: 150),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  constraints: const BoxConstraints(minHeight: 40),
  decoration: BoxDecoration(
    color: selected ? AppColors.primary : AppColors.surface,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(
      color: selected ? AppColors.primary : AppColors.divider,
    ),
  ),
```

- [ ] **Step 5: スライダーのつまみを大きくする**

`SliderTheme.of(context).copyWith(...)` に `thumbRadius: 12.0` を追加する（line 112付近）：

```dart
// 変更前
data: SliderTheme.of(context).copyWith(
  activeTrackColor: AppColors.primary,
  inactiveTrackColor: AppColors.primaryLight,
  thumbColor: AppColors.primary,
  overlayColor: AppColors.primary.withValues(alpha: 0.1),
  trackHeight: 4,
),
// 変更後
data: SliderTheme.of(context).copyWith(
  activeTrackColor: AppColors.primary,
  inactiveTrackColor: AppColors.primaryLight,
  thumbColor: AppColors.primary,
  overlayColor: AppColors.primary.withValues(alpha: 0.1),
  trackHeight: 4,
  thumbRadius: 12.0,
),
```

- [ ] **Step 6: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/input_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 7: コミットする**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && git add lib/screens/input_screen.dart && git commit -m "style: add hero text, pill button, chip height, and larger card radius to input_screen"
```

---

### Task 7: shopping_list_screen.dart の進捗バーとグラデーションを更新

**Files:**
- Modify: `lib/screens/shopping_list_screen.dart`

- [ ] **Step 1: 進捗バーの色を accent に変更する**

`_buildShoppingTab` 内の `LinearProgressIndicator` の `color` を変更する：

```dart
// 変更前
color: AppColors.success,
// 変更後
color: AppColors.accent,
```

- [ ] **Step 2: 予算サマリーカードのグラデーションを更新する**

`_buildBudgetSummary` 内のグラデーション：

```dart
// 変更前
colors: [Color(0xFFFF8A50), AppColors.primary],
// 変更後
colors: [Color(0xFFFF7A50), AppColors.primary],
```

- [ ] **Step 3: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/shopping_list_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 4: コミットする**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && git add lib/screens/shopping_list_screen.dart && git commit -m "style: update progress bar to accent color and unify gradient in shopping_list_screen"
```

---

### Task 8: plan_result_screen.dart の Colors.red を AppColors.danger に置換

**Files:**
- Modify: `lib/screens/plan_result_screen.dart`

- [ ] **Step 1: Colors.red を AppColors.danger に置換する（3箇所）**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && grep -n "Colors.red" lib/screens/plan_result_screen.dart
```

出力が3行であることを確認し、全3箇所を `AppColors.danger` に置換する。

- [ ] **Step 2: 解析する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/screens/plan_result_screen.dart
```

期待される出力: エラーなし

- [ ] **Step 3: コミットする**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && git add lib/screens/plan_result_screen.dart && git commit -m "style: replace Colors.red with AppColors.danger in plan_result_screen"
```

---

### Task 9: 最終監査 — ハードコード色の全消去確認

**Files:** 全 `lib/` 配下

- [ ] **Step 1: ハードコード色が残っていないか全体チェックする**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && grep -rn "Color(0x" lib/screens/ lib/widgets/ lib/main.dart
```

許容される残余（グラデーション・シャドウのインラインカラーのみ）:
- `lib/screens/swipe_screen.dart`: `Color(0xFFFF7A50)`, `Color(0xFF9B8FFF)` — グラデーション開始色（仕様通り）
- `lib/screens/shopping_list_screen.dart`: `Color(0xFFFF7A50)` — グラデーション開始色（仕様通り）
- `lib/screens/liked_screen.dart`: `Color(0x1AFF4D2D)` — カードシャドウ色（spec 2.3 のシャドウ定義）
- `lib/main.dart`: インライン `Color(0x...)` のヒットは想定なし — 全定数が AppColors 名前付き定数に置換済みのため

上記以外が出力された場合は対応する。

- [ ] **Step 2: flutter analyze を全体に実行する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && flutter analyze lib/
```

期待される出力: エラー（error）ゼロ。`info` は許容。

- [ ] **Step 3: 全体コミットとタグ付け**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app && git add -A && git commit -m "style: complete Vibrant Flat UI redesign - all screens unified"
```

---

## チェックリスト（完了基準）

- [ ] `flutter analyze` でエラーゼロ
- [ ] 全画面で `AppColors` 参照に統一（許容グラデーション色を除く）
- [ ] BottomNav のアクティブタブにピル型背景が表示される
- [ ] `swipe_screen` と `liked_screen` の AppBar が透明・ダークテキストに統一
- [ ] `input_screen` にヒーローテキスト「今日、何食べる？」が表示される
- [ ] 提案ボタンがピル型（radius 100）になっている
- [ ] 買い物リストの進捗バーが Accent（イエロー）になっている
- [ ] `recipe_detail_screen` にハードコード色が残っていない
- [ ] `plan_result_screen` の `Colors.red` が `AppColors.danger` に変わっている

---

## QA 確認画面

実装後、以下の全画面を実機またはシミュレーターで目視確認する：

1. **ホーム（入力画面）** — ヒーローテキスト・ピル型ボタン・新カラー
2. **スワイプ画面** — 透明AppBar・新グラデーション
3. **いいね画面** — 透明AppBar・カード型リスト・ピルタグ
4. **レシピ詳細** — 新Primary色のAppBar・ドット・ステップ番号
5. **買い物リスト** — Accentの進捗バー・新グラデーション
6. **プラン結果** — 予算オーバー表示がdanger色
7. **BottomNav** — アクティブタブのピル型背景

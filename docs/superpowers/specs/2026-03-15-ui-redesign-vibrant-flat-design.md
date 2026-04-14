# UI Redesign: Vibrant Flat — 設計ドキュメント

**日付**: 2026-03-15
**対象アプリ**: 献立提案アプリ（kondate_app）
**スタイル**: Vibrant Flat（Pop系・食欲をそそる・万人受け）

---

## 1. 背景・目的

現状のUIは画面ごとに色やスタイルが不統一で安っぽく見える。
- `swipe_screen.dart` と `liked_screen.dart` が `Color(0xFFFF8C42)` をハードコード
- `recipe_detail_screen.dart` が最も多くの色をハードコード（6箇所以上）
- appBarの扱いが画面ごとにバラバラ（透明・オレンジ背景が混在）
- カードの角丸・シャドウが不統一
- タイポグラフィに重みがなく、ポップ感が出ていない

**目標**: 一人暮らし学生・社会人をターゲットにした、食欲をそそる「楽しいけど安っぽくない」UIへ刷新。

---

## 2. デザインシステム

### 2.1 カラーパレット

```dart
// lib/main.dart AppColors（最終確定値 — 実装はこのブロックを正とする）
class AppColors {
  static const primary        = Color(0xFFFF4D2D); // ホットオレンジ（変更）
  static const primaryLight   = Color(0xFFFFEDE8); // オレンジライト（変更）
  static const accent         = Color(0xFFFFD23F); // ゴールドイエロー（新規）
  static const secondary      = Color(0xFF6C63FF); // パープル（外食・変更なし）
  static const secondaryLight = Color(0xFFEEEDFF); // パープルライト（変更なし）
  static const background     = Color(0xFFFFF8F0); // ソフトクリーム（変更）
  static const surface        = Color(0xFFFFFFFF); // カード白（変更なし）
  static const textPrimary    = Color(0xFF1A1A1A); // ほぼ黒（変更）
  static const textSecondary  = Color(0xFF6B6B6B); // グレー（変更）
  static const divider        = Color(0xFFEEEEEE); // 薄グレー（変更）
  static const success        = Color(0xFF22C55E); // グリーン（変更）
  static const danger         = Color(0xFFFF3B30); // レッド（変更なし）
}
```

**使い方の原則**:
- Primary は CTA・アクティブ状態・アイコン強調のみ
- Accent（イエロー）はバッジ・タグ・進捗バーのみ
- 1画面に Primary + Accent の両方を大きく使わない

**アクセシビリティ注意**:
- Primary（`0xFFFF4D2D`）を小さいテキスト（18px未満）として直接 background 上に表示しない
- Primary テキストはピル型の Primary 背景の上に白テキストとして使用する（コントラスト確保）

### 2.2 タイポグラフィ

| 用途 | Weight | サイズ | letter-spacing |
|------|--------|--------|----------------|
| ヒーロー見出し | Black(900) | 32px | -0.5px |
| セクション見出し | Bold(700) | 20px | -0.3px |
| カード見出し | Bold(700) | 18–22px | -0.3px |
| ボディ | Regular(400) | 14–15px | 0 |
| ラベル・タグ | SemiBold(600) | 11–13px | 0.3px |

- システムフォント（San Francisco / iOS）を使用（追加パッケージ不要）
- 細い weight（Light/Thin）は使わない

### 2.3 カード・コンポーネント共通ルール

```
角丸:     20px（統一）
シャドウ:  BoxShadow(color: Color(0x1AFF4D2D), blurRadius: 24, offset: Offset(0, 4))
内部余白:  16–20px
```

### 2.4 ボタン

```
高さ:      56px
角丸:      100px（ピル型）
スタイル:  ベタ塗り（グラデーションなし）
テキスト:  SemiBold 15px
```

### 2.5 グラデーション（カードヘッダー）

```dart
// 自炊カード（左上→右下）
[Color(0xFFFF7A50), Color(0xFFFF4D2D)]
// ※ 0xFFFF7A50 は primary より明るいグラデーション開始色。
//   旧 primary (0xFFFF6B35) の代替として使用。AppColors には含めず、
//   グラデーション定義でのみインライン使用する。

// 外食カード（左上→右下）
[Color(0xFF9B8FFF), Color(0xFF6C63FF)]  // 変更なし

// 買い物リスト 予算サマリーカード（左上→右下）
[Color(0xFFFF7A50), Color(0xFFFF4D2D)]  // 自炊カードと同じグラデーション
```

---

## 3. 画面別変更仕様

### 3.1 AppColors の更新（main.dart）

以下を変更（section 2.1 のコードブロックが正とする）:

| 定数 | 旧値 | 新値 |
|------|------|------|
| `primary` | `0xFFFF6B35` | `0xFFFF4D2D` |
| `primaryLight` | `0xFFFFE8DF` | `0xFFFFEDE8` |
| `accent` | （存在しない）| `0xFFFFD23F`（新規追加） |
| `background` | `0xFFF2F2F7` | `0xFFFFF8F0` |
| `textPrimary` | `0xFF1C1C1E` | `0xFF1A1A1A` |
| `textSecondary` | `0xFF8E8E93` | `0xFF6B6B6B` |
| `divider` | `0xFFE5E5EA` | `0xFFEEEEEE` |
| `success` | `0xFF34C759` | `0xFF22C55E` |

### 3.2 BottomNavigation（main.dart）

**現状**: アイコン＋小テキスト、シンプル
**変更**:
- アクティブタブ: Primaryカラーのピル型背景を追加
  - サイズ: `icon + label + 水平padding 16px（各辺）`、`IntrinsicWidth` で幅を決定
  - 高さ: 36px、`borderRadius: 18px`
- アクティブアイコン・テキスト: 白に変更（ピル背景の上）
- ナビゲーションバー全体の高さ: 60px（現状 56px から微増）

### 3.3 入力画面（input_screen.dart）

**変更**:
- AppBar を廃止し、ScrollView 冒頭にヒーローテキストを配置
  - 「今日、何食べる？」FontWeight.w900 28px letterSpacing -0.5
  - サブテキスト「条件を選んで献立を提案」textSecondary 13px
- 気分チップ: 高さ 40px、選択時は Primary ベタ塗り＋白テキスト、未選択は surface＋divider border
- 予算スライダーのつまみ: Primary色、サイズアップ（`SliderTheme` で調整）
- 「献立を提案する」ボタン: フル幅ピル型、Primary色ベタ塗り、56px

### 3.4 スワイプ画面（swipe_screen.dart）

**変更**:
- `backgroundColor`: ハードコード `0xFFFFF8F0` → `AppColors.background`
- AppBar: `backgroundColor: Color(0xFFFF8C42)` → `backgroundColor: Colors.transparent`、`foregroundColor: AppColors.textPrimary`
- AppBar `actions` 内の `TextButton.icon`: `color: Colors.white`（icon・label 共）→ `color: AppColors.textPrimary`（`foregroundColor` は TextButton.icon に効かないため明示指定）
- カードグラデーション: ハードコード値 → section 2.5 の定義に変更

### 3.5 いいね画面（liked_screen.dart）

**変更**:
- `backgroundColor`: ハードコード `0xFFFFF8F0` → `AppColors.background`
- AppBar: `backgroundColor: Color(0xFFFF8C42)` → `backgroundColor: Colors.transparent`、`foregroundColor: AppColors.textPrimary`
- リストアイテムをカード化: 角丸 20px、section 2.3 のシャドウ、カード間マージン 10px
- 自炊／外食タグ: ピル型チップ（Primary / Secondary 色）

### 3.6 買い物リスト画面（shopping_list_screen.dart）

**変更**:
- 進捗バーの色: `AppColors.success` → `AppColors.accent`（ゴール感強調）
- 予算サマリーカードのグラデーション: ハードコード `Color(0xFFFF8A50)` → section 2.5 の買い物リスト用グラデーション定義に変更

### 3.7 レシピ詳細画面（recipe_detail_screen.dart）

ハードコード色を以下のマッピングで AppColors に統一。**各 hex 値はファイル内に複数箇所存在するため、全出現箇所を置換すること**（1行だけでなくファイル全体を検索すること）。

| ハードコード値 | 変更後 | 備考 |
|---------------|--------|------|
| `Color(0xFFFFF8F0)` | `AppColors.background` | 1箇所 |
| `Color(0xFFFF8C42)` | `AppColors.primary` | 5箇所（73, 89, 102, 130, 154行付近） |
| `Color(0xFF5B8CFF)` | `AppColors.secondary` | 1箇所（`_infoChip()` の引数として渡される） |
| `Color(0xFF555555)` | `AppColors.textSecondary` | 1箇所 |
| `Color(0xFF333333)` | `AppColors.textPrimary` | 1箇所（`_sectionTitle` ヘルパー内） |

### 3.8 冷蔵庫画面（fridge_screen.dart）

変更なし（AppColors 参照済み）

### 3.9 ペイウォール画面（paywall_screen.dart）

変更なし（グラデーションは AppColors.primary 参照済みのため自動追随）

### 3.10 プラン結果画面（plan_result_screen.dart）

直接編集は最小限だが、AppColors 更新の影響で表示が変化する。**QA 対象に含めること**。

**変更内容**:
- `Colors.red`（予算オーバー表示、3箇所）→ `AppColors.danger` に置換（ハードコード除去）
- その他の色はすべて AppColors 参照済みのため変更不要。ただし AppColors の値変更により `primary`・`primaryLight` の表示色が変わる

---

## 4. 変更しないもの

- ビジネスロジック（サブスク判定、利用回数制限）
- データ層（DatabaseService, GeminiService 等）
- 画面構成・ナビゲーション構造
- `result_screen.dart`（「swipe_screen に置き換え済み」コメントのみのファイル）

---

## 5. 実装優先順位

1. `main.dart` — AppColors 更新 + BottomNavigation
2. `swipe_screen.dart` + `liked_screen.dart` — 色統一・AppBar統一
3. `recipe_detail_screen.dart` — ハードコード色を AppColors に置換
4. `input_screen.dart` — ヒーローテキスト・チップ・ボタン
5. `liked_screen.dart` — リストアイテムカード化
6. `shopping_list_screen.dart` — 進捗バー色・グラデーション

---

## 6. 成功基準

- `flutter analyze` でエラーゼロ
- 全画面で `AppColors` からの参照に統一（ハードコード色なし）
- appBar スタイルが全画面で統一されている（透明 or AppColors.background）
- BottomNav のアクティブ状態がビジュアルに明確（ピル型背景）

---

## 7. 影響範囲

| ファイル | 変更量 | 内容 |
|---------|--------|------|
| `lib/main.dart` | 中 | AppColors 更新 + BottomNav ピル型 |
| `lib/screens/input_screen.dart` | 大 | ヒーローテキスト・チップ・ボタン |
| `lib/screens/swipe_screen.dart` | 小 | 色参照の統一・AppBar |
| `lib/screens/liked_screen.dart` | 中 | カード化 + 色統一・AppBar |
| `lib/screens/recipe_detail_screen.dart` | 小 | ハードコード色を AppColors に置換 |
| `lib/screens/shopping_list_screen.dart` | 小 | 進捗バー色・グラデーション |
| `lib/screens/plan_result_screen.dart` | 小 | `Colors.red` → `AppColors.danger`（3箇所）|
| その他 | なし | — |

# Phase 1: プロフィール・オンボーディング設計書

**作成日:** 2026-04-09
**対象アプリ:** kondate_app（献立提案アプリ）

---

## 概要

ユーザーごとに献立提案をカスタマイズするため、プロフィール設定機能とオンボーディング画面を追加する。初回起動時にウィザード形式で設定を促し、その後はプロフィールタブからいつでも変更可能にする。

---

## スコープ（フェーズ1）

- 初回起動オンボーディング（ウィザード形式）
- プロフィールタブの新設
- アレルギー・苦手食材の除外設定（固定リスト + 自由入力）
- 調理時間の上限フィルター（スライダー）
- 性別・人数のデフォルト値保存
- GeminiプロンプトへのアレルギーおよびCook時間条件の反映

**スコープ外（フェーズ2以降）:**
- 栄養・カロリー管理
- 食事ログ・ストリーク
- 作り置きモード

---

## データ構造

### UserProfile（SharedPreferences に保存）

| キー | 型 | デフォルト | 説明 |
|------|----|-----------|------|
| `profile_gender` | String | `'未回答'` | '男性' / '女性' / '未回答' |
| `profile_people` | int | `1` | 1〜4人 |
| `profile_max_cook_minutes` | int | `0` | 0=制限なし、それ以外は上限分数 |
| `profile_allergens` | List\<String\> | `[]` | 固定アレルゲンの選択リスト |
| `profile_custom_avoid_foods` | List\<String\> | `[]` | 自由入力の苦手食材 |
| `profile_onboarding_done` | bool | `false` | 初回オンボーディング完了フラグ |

### UserProfileService（新規作成）

`lib/services/user_profile_service.dart` に実装。SharedPreferencesの読み書きを一元管理するシングルトン。

```
UserProfileService
├── Future<void> initialize()
├── String get gender
├── int get people
├── int get maxCookMinutes
├── List<String> get allergens
├── List<String> get customAvoidFoods
├── bool get isOnboardingDone
├── Future<void> saveGender(String)
├── Future<void> savePeople(int)
├── Future<void> saveMaxCookMinutes(int)
├── Future<void> saveAllergens(List<String>)
├── Future<void> saveCustomAvoidFoods(List<String>)
├── Future<void> markOnboardingDone()
└── List<String> get allAvoidFoods  // allergens + customAvoidFoods を結合
```

---

## オンボーディングフロー

### 表示条件
- `isOnboardingDone == false` の場合、アプリ起動時に `OnboardingScreen` を表示
- スキップしても `isOnboardingDone = true` に設定し、2度と自動表示しない

### 画面構成（4ステップ）

```
ステップ1：基本設定
  - 性別（男性 / 女性 / 未回答）
  - 何人暮らし（1〜4人）

ステップ2：調理時間
  - スライダー（制限なし 〜 120分、15分刻み）
  - 「制限なし」がデフォルト

ステップ3：アレルギー・苦手食材
  - 固定リスト（タップでオン/オフ）：
    えび・カニ・小麦・乳製品・卵・ナッツ・そば・魚介・豚肉・牛肉
  - 自由入力フィールド（Enterで追加、タグ表示・削除可）

ステップ4：完了
  - 「設定完了！献立を提案してもらいましょう」
  - 「はじめる」ボタン → ホームへ遷移
```

### ナビゲーション
- 各ステップに「次へ」「戻る」ボタン
- ステップ1のみ「スキップ」リンクあり（全ステップをスキップ）
- プログレスインジケーター（●●●○ 形式）表示

---

## プロフィールタブ

### BottomNav への追加
- 現在の5タブ（ホーム・いいね・買い物・プラン・冷蔵庫）に「👤 プロフィール」を追加（index 5）
- アイコン：`Icons.person_rounded` / `Icons.person_outline_rounded`

### 画面構成

```
プロフィール画面
├── セクション「基本設定」
│   ├── 性別（タップ選択、InputScreenと同じUI）
│   └── 何人暮らし（タップ選択、InputScreenと同じUI）
├── セクション「調理設定」
│   └── 調理時間の上限（スライダー）
│       ラベル：「制限なし」〜「120分以内」
└── セクション「アレルギー・苦手食材」
    ├── 固定アレルゲン（チップ選択）
    └── 自由入力（入力フォーム + タグリスト）
```

- 変更は即時保存（保存ボタン不要）
- 各セクションは `_card()` ウィジェットで統一

---

## InputScreen への反映

### デフォルト値の適用
- `InputScreen` の `initState` で `UserProfileService` から性別・人数を読み込み、初期値として設定
- ユーザーはその場で変更可能（プロフィールには反映されない、セッション内のみ）

### 調理時間バッジ
- `maxCookMinutes > 0` の場合、InputScreen のカード上部に「⏱ XX分以内」バッジを表示
- バッジタップで調理時間スライダーカードへスクロール（任意）

---

## Gemini プロンプトへの反映

`GeminiService.getKondate()` と `GeminiService.getPlan()` の両方に以下を追加。

### アレルギー・除外食材
```dart
final avoidFoods = UserProfileService().allAvoidFoods;
final avoidInstruction = avoidFoods.isNotEmpty
    ? '【除外食材・アレルギー】以下の食材を使った料理は絶対に提案しないこと: ${avoidFoods.join("、")}'
    : '';
```

### 調理時間
```dart
final maxCook = UserProfileService().maxCookMinutes;
final cookTimeInstruction = maxCook > 0
    ? '【調理時間】${maxCook}分以内で作れる料理のみ提案すること。'
    : '';
```

---

## 実装ファイル一覧

| ファイル | 変更種別 | 内容 |
|---------|---------|------|
| `lib/services/user_profile_service.dart` | 新規 | プロフィールの読み書き |
| `lib/screens/onboarding_screen.dart` | 新規 | 4ステップオンボーディング |
| `lib/screens/profile_screen.dart` | 新規 | プロフィール設定画面 |
| `lib/main.dart` | 変更 | BottomNavにプロフィールタブ追加、起動時オンボーディング制御 |
| `lib/screens/input_screen.dart` | 変更 | プロフィールからデフォルト値読み込み、調理時間バッジ |
| `lib/services/gemini_service.dart` | 変更 | アレルギー・調理時間の除外条件をプロンプトに追加 |

---

## 固定アレルゲンリスト

日本の食品表示基準（特定原材料）を参考に選定：

- えび・カニ・小麦・乳製品・卵・ナッツ（落花生含む）・そば・魚介全般・豚肉・牛肉・鶏肉・大豆

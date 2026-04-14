# Phase 1: プロフィール・オンボーディング実装プラン

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ユーザープロフィール（性別・人数・調理時間・アレルギー）を初回オンボーディングで設定し、プロフィールタブから変更可能にする。設定値はGeminiプロンプトに反映する。

**Architecture:** `UserProfileService`（SharedPreferencesシングルトン）でプロフィールを一元管理。`OnboardingScreen`（4ステップウィザード）を初回起動時に表示、`ProfileScreen`（常設タブ）からいつでも変更可能。設定値は`GeminiService`のプロンプトに自動反映。

**Tech Stack:** Flutter, Dart, SharedPreferences（既存依存）

---

## ファイル構成

| ファイル | 変更種別 | 責務 |
|---------|---------|------|
| `lib/services/user_profile_service.dart` | 新規 | プロフィールのSharedPreferences読み書き |
| `test/services/user_profile_service_test.dart` | 新規 | UserProfileServiceのユニットテスト |
| `lib/screens/onboarding_screen.dart` | 新規 | 初回起動4ステップウィザード |
| `lib/screens/profile_screen.dart` | 新規 | プロフィール設定タブ画面 |
| `lib/main.dart` | 変更 | initialize追加・タブ追加・オンボーディング起動 |
| `lib/screens/input_screen.dart` | 変更 | プロフィールからデフォルト値読み込み・調理時間バッジ |
| `lib/services/gemini_service.dart` | 変更 | アレルギー・調理時間をプロンプトに追加 |

---

## Task 1: UserProfileService を実装する

**Files:**
- Create: `lib/services/user_profile_service.dart`

- [ ] **Step 1: ファイルを作成する**

`lib/services/user_profile_service.dart` を以下の内容で作成：

```dart
import 'package:shared_preferences/shared_preferences.dart';

class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  static const _keyGender = 'profile_gender';
  static const _keyPeople = 'profile_people';
  static const _keyMaxCookMinutes = 'profile_max_cook_minutes';
  static const _keyAllergens = 'profile_allergens';
  static const _keyCustomAvoidFoods = 'profile_custom_avoid_foods';
  static const _keyOnboardingDone = 'profile_onboarding_done';

  String _gender = '未回答';
  int _people = 1;
  int _maxCookMinutes = 0;
  List<String> _allergens = [];
  List<String> _customAvoidFoods = [];
  bool _isOnboardingDone = false;

  String get gender => _gender;
  int get people => _people;
  int get maxCookMinutes => _maxCookMinutes;
  List<String> get allergens => List.unmodifiable(_allergens);
  List<String> get customAvoidFoods => List.unmodifiable(_customAvoidFoods);
  bool get isOnboardingDone => _isOnboardingDone;
  List<String> get allAvoidFoods => [..._allergens, ..._customAvoidFoods];

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _gender = prefs.getString(_keyGender) ?? '未回答';
    _people = prefs.getInt(_keyPeople) ?? 1;
    _maxCookMinutes = prefs.getInt(_keyMaxCookMinutes) ?? 0;
    _allergens = prefs.getStringList(_keyAllergens) ?? [];
    _customAvoidFoods = prefs.getStringList(_keyCustomAvoidFoods) ?? [];
    _isOnboardingDone = prefs.getBool(_keyOnboardingDone) ?? false;
  }

  Future<void> saveGender(String value) async {
    _gender = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyGender, value);
  }

  Future<void> savePeople(int value) async {
    _people = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyPeople, value);
  }

  Future<void> saveMaxCookMinutes(int value) async {
    _maxCookMinutes = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyMaxCookMinutes, value);
  }

  Future<void> saveAllergens(List<String> value) async {
    _allergens = List.from(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyAllergens, value);
  }

  Future<void> saveCustomAvoidFoods(List<String> value) async {
    _customAvoidFoods = List.from(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyCustomAvoidFoods, value);
  }

  Future<void> markOnboardingDone() async {
    _isOnboardingDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, true);
  }
}
```

- [ ] **Step 2: テストを書く**

`test/services/user_profile_service_test.dart` を作成：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kondate_app/services/user_profile_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await UserProfileService().initialize();
  });

  group('UserProfileService', () {
    test('初期値が正しい', () {
      final s = UserProfileService();
      expect(s.gender, '未回答');
      expect(s.people, 1);
      expect(s.maxCookMinutes, 0);
      expect(s.allergens, []);
      expect(s.customAvoidFoods, []);
      expect(s.isOnboardingDone, false);
    });

    test('性別を保存・取得できる', () async {
      final s = UserProfileService();
      await s.saveGender('男性');
      expect(s.gender, '男性');
    });

    test('人数を保存・取得できる', () async {
      final s = UserProfileService();
      await s.savePeople(3);
      expect(s.people, 3);
    });

    test('調理時間を保存・取得できる', () async {
      final s = UserProfileService();
      await s.saveMaxCookMinutes(30);
      expect(s.maxCookMinutes, 30);
    });

    test('allAvoidFoods はアレルゲンと苦手食材を結合する', () async {
      final s = UserProfileService();
      await s.saveAllergens(['えび', '小麦']);
      await s.saveCustomAvoidFoods(['パクチー']);
      expect(s.allAvoidFoods, ['えび', '小麦', 'パクチー']);
    });

    test('オンボーディング完了フラグを設定できる', () async {
      final s = UserProfileService();
      expect(s.isOnboardingDone, false);
      await s.markOnboardingDone();
      expect(s.isOnboardingDone, true);
    });

    test('initialize() で保存済みの値を復元する', () async {
      SharedPreferences.setMockInitialValues({
        'profile_gender': '女性',
        'profile_people': 2,
        'profile_max_cook_minutes': 45,
        'profile_allergens': ['えび'],
        'profile_custom_avoid_foods': ['レバー'],
        'profile_onboarding_done': true,
      });
      await UserProfileService().initialize();
      final s = UserProfileService();
      expect(s.gender, '女性');
      expect(s.people, 2);
      expect(s.maxCookMinutes, 45);
      expect(s.allergens, ['えび']);
      expect(s.customAvoidFoods, ['レバー']);
      expect(s.isOnboardingDone, true);
    });
  });
}
```

- [ ] **Step 3: テストを実行して確認する**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app
flutter test test/services/user_profile_service_test.dart
```

期待出力: All tests pass

- [ ] **Step 4: コミット**

```bash
git add lib/services/user_profile_service.dart test/services/user_profile_service_test.dart
git commit -m "feat: add UserProfileService for profile persistence"
```

---

## Task 2: GeminiService にアレルギー・調理時間を反映する

**Files:**
- Modify: `lib/services/gemini_service.dart`

- [ ] **Step 1: getKondate にアレルギー・調理時間の指示を追加する**

`lib/services/gemini_service.dart` の `getKondate` メソッドで、`import` の直下に以下のインポートを追加：

```dart
import 'user_profile_service.dart';
```

`getKondate` メソッド内の `final mealSlotInstruction = ...` の直後に追加：

```dart
    final profile = UserProfileService();
    final avoidFoods = profile.allAvoidFoods;
    final avoidInstruction = avoidFoods.isNotEmpty
        ? '【除外食材・アレルギー】以下の食材を使った料理は絶対に提案しないこと: ${avoidFoods.join("、")}'
        : '';
    final cookTimeInstruction = profile.maxCookMinutes > 0
        ? '【調理時間】${profile.maxCookMinutes}分以内で作れる料理のみ提案すること。'
        : '';
```

promptの `$eatOutInstruction$keywordSection$fridgeSection` の後に `$avoidSection$cookTimeSection` を追加する。まず変数定義を追加：

```dart
    final avoidSection = avoidInstruction.isNotEmpty ? '\n$avoidInstruction\n' : '';
    final cookTimeSection = cookTimeInstruction.isNotEmpty ? '\n$cookTimeInstruction\n' : '';
```

promptの該当箇所を変更：

```dart
    final prompt = '''
あなたは献立提案の専門家です。以下の条件に合う献立を${count}件提案してください。
$eatOutInstruction$keywordSection$fridgeSection$avoidSection$cookTimeSection
```

- [ ] **Step 2: getPlan にも同様に追加する**

`getPlan` メソッドの `final fridgeText = ...` の直後に追加：

```dart
    final profile = UserProfileService();
    final avoidFoods = profile.allAvoidFoods;
    final avoidText = avoidFoods.isNotEmpty
        ? '除外食材・アレルギー（絶対に使わないこと）: ${avoidFoods.join("、")}'
        : '';
    final cookTimeText = profile.maxCookMinutes > 0
        ? '調理時間: 1食あたり${profile.maxCookMinutes}分以内'
        : '';
```

promptの条件リスト（`- 食材購入予算:` の上）に追加：

```dart
${avoidText.isNotEmpty ? '$avoidText\n' : ''}${cookTimeText.isNotEmpty ? '$cookTimeText\n' : ''}
```

- [ ] **Step 3: アナライズして確認**

```bash
flutter analyze lib/services/gemini_service.dart
```

期待出力: No errors

- [ ] **Step 4: コミット**

```bash
git add lib/services/gemini_service.dart
git commit -m "feat: add allergy and cook time filters to Gemini prompts"
```

---

## Task 3: main.dart を更新する

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: UserProfileService の initialize を main() に追加する**

`lib/main.dart` の `main()` 関数内、`runApp` の前に追加：

```dart
import 'services/user_profile_service.dart';
```

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ... 既存コード ...
  await SubscriptionService().initialize();
  await IngredientPriceService().initializeDefaults();
  await UserProfileService().initialize();  // ← 追加
  runApp(const KondateApp());
}
```

- [ ] **Step 2: BottomNav にプロフィールタブを追加する**

`lib/main.dart` のファイル先頭 import 群に追加：

```dart
import 'screens/profile_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/user_profile_service.dart';
```

`_MainShellState` の `_pages` ゲッターを以下に変更：

```dart
  List<Widget> get _pages => [
    const InputScreen(),
    LikedScreen(key: _likedKey),
    SavedShoppingListsScreen(key: _shoppingKey),
    SavedPlansScreen(key: _savedKey),
    const FridgeScreen(),
    const ProfileScreen(),
  ];
```

`build()` メソッド内の BottomNav `Row` に6つ目のアイテムを追加：

```dart
_navItem(0, Icons.home_rounded, Icons.home_outlined, 'ホーム'),
_navItem(1, Icons.favorite_rounded, Icons.favorite_border_rounded, 'いいね'),
_navItem(2, Icons.shopping_cart_rounded, Icons.shopping_cart_outlined, '買い物'),
_navItem(3, Icons.bookmark_rounded, Icons.bookmark_border_rounded, 'プラン'),
_navItem(4, Icons.kitchen_rounded, Icons.kitchen_outlined, '冷蔵庫'),
_navItem(5, Icons.person_rounded, Icons.person_outline_rounded, 'プロフィール'),
```

- [ ] **Step 3: 初回起動時にオンボーディングを表示する**

`_MainShellState` に `initState` を追加（現在 `initState` は存在しない）：

```dart
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!UserProfileService().isOnboardingDone) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(),
            fullscreenDialog: true,
          ),
        );
      }
    });
  }
```

- [ ] **Step 4: アナライズして確認**

```bash
flutter analyze lib/main.dart
```

期待出力: No errors

- [ ] **Step 5: コミット（Task 4,5 完了後でもOK）**

```bash
git add lib/main.dart
git commit -m "feat: add profile tab and onboarding trigger to app shell"
```

---

## Task 4: OnboardingScreen を実装する

**Files:**
- Create: `lib/screens/onboarding_screen.dart`

- [ ] **Step 1: OnboardingScreen を作成する**

`lib/screens/onboarding_screen.dart` を以下の内容で作成：

```dart
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/user_profile_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _service = UserProfileService();
  int _step = 0;

  String _gender = '未回答';
  int _people = 1;
  int _maxCookMinutes = 0;
  final Set<String> _selectedAllergens = {};
  final List<String> _customAvoidFoods = [];
  final TextEditingController _avoidController = TextEditingController();

  static const _fixedAllergens = [
    'えび', 'カニ', '小麦', '乳製品', '卵', 'ナッツ', 'そば', '魚介', '豚肉', '牛肉', '鶏肉', '大豆',
  ];
  static const _genders = ['男性', '女性', '未回答'];
  static const _totalSteps = 4;

  @override
  void initState() {
    super.initState();
    _gender = _service.gender;
    _people = _service.people;
    _maxCookMinutes = _service.maxCookMinutes;
    _selectedAllergens.addAll(_service.allergens);
    _customAvoidFoods.addAll(_service.customAvoidFoods);
  }

  @override
  void dispose() {
    _avoidController.dispose();
    super.dispose();
  }

  Future<void> _saveAndFinish() async {
    await _service.saveGender(_gender);
    await _service.savePeople(_people);
    await _service.saveMaxCookMinutes(_maxCookMinutes);
    await _service.saveAllergens(_selectedAllergens.toList());
    await _service.saveCustomAvoidFoods(List.from(_customAvoidFoods));
    await _service.markOnboardingDone();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _skip() async {
    await _service.markOnboardingDone();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: [
          if (_step == 0)
            TextButton(
              onPressed: _skip,
              child: const Text('スキップ', style: TextStyle(color: AppColors.textSecondary)),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // プログレスインジケーター
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: List.generate(_totalSteps, (i) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _step ? AppColors.primary : AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                )),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildStep(),
              ),
            ),
            // ナビゲーションボタン
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.divider),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => setState(() => _step--),
                        child: const Text('戻る', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      onPressed: _step < _totalSteps - 1
                          ? () => setState(() => _step++)
                          : _saveAndFinish,
                      child: Text(
                        _step < _totalSteps - 1 ? '次へ' : 'はじめる',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _buildStep1();
      case 1: return _buildStep2();
      case 2: return _buildStep3();
      case 3: return _buildStep4();
      default: return const SizedBox();
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('基本設定', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('あなたに合った献立を提案するために教えてください', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        const SizedBox(height: 28),
        const Text('性別', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Row(
          children: _genders.map((g) {
            final selected = _gender == g;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _gender = g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                  ),
                  child: Center(
                    child: Text(g, style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    )),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        const Text('何人暮らし', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Row(
          children: [1, 2, 3, 4].map((n) {
            final selected = _people == n;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _people = n),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                  ),
                  child: Center(
                    child: Text('$n人', style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    )),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    final label = _maxCookMinutes == 0 ? '制限なし' : '${_maxCookMinutes}分以内';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('調理時間', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('1食あたりの調理時間の上限を設定できます', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primary)),
              const SizedBox(height: 16),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: AppColors.primary,
                  inactiveTrackColor: AppColors.primaryLight,
                  thumbColor: AppColors.primary,
                  overlayColor: AppColors.primary.withValues(alpha: 0.1),
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                ),
                child: Slider(
                  value: _maxCookMinutes.toDouble(),
                  min: 0,
                  max: 120,
                  divisions: 8,
                  onChanged: (v) => setState(() => _maxCookMinutes = v.toInt()),
                ),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('制限なし', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  Text('120分', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('アレルギー・苦手食材', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('選択した食材を使った料理は提案しません', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        const SizedBox(height: 24),
        const Text('アレルゲン', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _fixedAllergens.map((a) {
            final selected = _selectedAllergens.contains(a);
            return GestureDetector(
              onTap: () => setState(() {
                if (selected) _selectedAllergens.remove(a);
                else _selectedAllergens.add(a);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                ),
                child: Text(a, style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  fontSize: 14,
                )),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        const Text('その他の苦手食材', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _avoidController,
                  decoration: const InputDecoration(
                    hintText: '例：パクチー、レバー',
                    hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onSubmitted: _addCustomFood,
                ),
              ),
              GestureDetector(
                onTap: () => _addCustomFood(_avoidController.text),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.add, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
        ),
        if (_customAvoidFoods.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _customAvoidFoods.map((food) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(food, style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => setState(() => _customAvoidFoods.remove(food)),
                    child: const Icon(Icons.close, size: 14, color: AppColors.primary),
                  ),
                ],
              ),
            )).toList(),
          ),
        ],
      ],
    );
  }

  void _addCustomFood(String value) {
    final name = value.trim();
    if (name.isEmpty || _customAvoidFoods.contains(name)) return;
    setState(() => _customAvoidFoods.add(name));
    _avoidController.clear();
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
          child: const Icon(Icons.check, color: AppColors.primary, size: 40),
        ),
        const SizedBox(height: 24),
        const Text('設定完了！', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        const Text(
          'あなたに合った献立を提案します\nプロフィールタブからいつでも変更できます',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.6),
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: アナライズして確認**

```bash
flutter analyze lib/screens/onboarding_screen.dart
```

期待出力: No errors

- [ ] **Step 3: コミット**

```bash
git add lib/screens/onboarding_screen.dart
git commit -m "feat: add OnboardingScreen wizard"
```

---

## Task 5: ProfileScreen を実装する

**Files:**
- Create: `lib/screens/profile_screen.dart`

- [ ] **Step 1: ProfileScreen を作成する**

`lib/screens/profile_screen.dart` を以下の内容で作成：

```dart
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/user_profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = UserProfileService();
  late String _gender;
  late int _people;
  late int _maxCookMinutes;
  late Set<String> _selectedAllergens;
  late List<String> _customAvoidFoods;
  final TextEditingController _avoidController = TextEditingController();

  static const _fixedAllergens = [
    'えび', 'カニ', '小麦', '乳製品', '卵', 'ナッツ', 'そば', '魚介', '豚肉', '牛肉', '鶏肉', '大豆',
  ];
  static const _genders = ['男性', '女性', '未回答'];

  @override
  void initState() {
    super.initState();
    _loadFromService();
  }

  void _loadFromService() {
    _gender = _service.gender;
    _people = _service.people;
    _maxCookMinutes = _service.maxCookMinutes;
    _selectedAllergens = Set.from(_service.allergens);
    _customAvoidFoods = List.from(_service.customAvoidFoods);
  }

  @override
  void dispose() {
    _avoidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cookLabel = _maxCookMinutes == 0 ? '制限なし' : '${_maxCookMinutes}分以内';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          const SliverAppBar(
            title: Text('プロフィール'),
            backgroundColor: Colors.transparent,
            pinned: true,
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 基本設定
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('基本設定'),
                      const SizedBox(height: 12),
                      _sectionLabel('性別'),
                      const SizedBox(height: 8),
                      Row(
                        children: _genders.map((g) {
                          final selected = _gender == g;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                setState(() => _gender = g);
                                await _service.saveGender(g);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.primaryLight : AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(g, style: TextStyle(
                                    color: selected ? AppColors.primary : AppColors.textSecondary,
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                    fontSize: 14,
                                  )),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      _sectionLabel('何人暮らし'),
                      const SizedBox(height: 8),
                      Row(
                        children: [1, 2, 3, 4].map((n) {
                          final selected = _people == n;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                setState(() => _people = n);
                                await _service.savePeople(n);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected ? AppColors.primaryLight : AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text('$n人', style: TextStyle(
                                    color: selected ? AppColors.primary : AppColors.textSecondary,
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                    fontSize: 14,
                                  )),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 調理設定
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('調理設定'),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('調理時間の上限', style: TextStyle(fontSize: 15, color: AppColors.textPrimary)),
                          Text(cookLabel, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.primary,
                          inactiveTrackColor: AppColors.primaryLight,
                          thumbColor: AppColors.primary,
                          overlayColor: AppColors.primary.withValues(alpha: 0.1),
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                        ),
                        child: Slider(
                          value: _maxCookMinutes.toDouble(),
                          min: 0,
                          max: 120,
                          divisions: 8,
                          onChanged: (v) => setState(() => _maxCookMinutes = v.toInt()),
                          onChangeEnd: (v) => _service.saveMaxCookMinutes(v.toInt()),
                        ),
                      ),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('制限なし', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          Text('120分', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // アレルギー・苦手食材
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('アレルギー・苦手食材'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _fixedAllergens.map((a) {
                          final selected = _selectedAllergens.contains(a);
                          return GestureDetector(
                            onTap: () async {
                              setState(() {
                                if (selected) _selectedAllergens.remove(a);
                                else _selectedAllergens.add(a);
                              });
                              await _service.saveAllergens(_selectedAllergens.toList());
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: selected ? AppColors.primary : AppColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                              ),
                              child: Text(a, style: TextStyle(
                                color: selected ? Colors.white : AppColors.textPrimary,
                                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                fontSize: 13,
                              )),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      _sectionLabel('その他の苦手食材'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _avoidController,
                                decoration: const InputDecoration(
                                  hintText: '例：パクチー、レバー',
                                  hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                onSubmitted: _addCustomFood,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _addCustomFood(_avoidController.text),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.add, color: Colors.white, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_customAvoidFoods.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _customAvoidFoods.map((food) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(food, style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () async {
                                    setState(() => _customAvoidFoods.remove(food));
                                    await _service.saveCustomAvoidFoods(List.from(_customAvoidFoods));
                                  },
                                  child: const Icon(Icons.close, size: 14, color: AppColors.primary),
                                ),
                              ],
                            ),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addCustomFood(String value) async {
    final name = value.trim();
    if (name.isEmpty || _customAvoidFoods.contains(name)) return;
    setState(() => _customAvoidFoods.add(name));
    _avoidController.clear();
    await _service.saveCustomAvoidFoods(List.from(_customAvoidFoods));
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
      child: child,
    );
  }

  Widget _sectionLabel(String label) {
    return Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3));
  }
}
```

- [ ] **Step 2: アナライズして確認**

```bash
flutter analyze lib/screens/profile_screen.dart
```

期待出力: No errors

- [ ] **Step 3: コミット**

```bash
git add lib/screens/profile_screen.dart
git commit -m "feat: add ProfileScreen settings tab"
```

---

## Task 6: InputScreen のデフォルト値を更新する

**Files:**
- Modify: `lib/screens/input_screen.dart`

- [ ] **Step 1: UserProfileService のインポートを追加する**

`lib/screens/input_screen.dart` の import 群に追加：

```dart
import '../services/user_profile_service.dart';
```

- [ ] **Step 2: initState でプロフィールからデフォルト値を読み込む**

`_loadFridgeItems()` の呼び出しの前に追加：

```dart
  @override
  void initState() {
    super.initState();
    _applyProfileDefaults();
    _loadFridgeItems();
  }

  void _applyProfileDefaults() {
    final profile = UserProfileService();
    _gender = profile.gender;
    _people = profile.people;
  }
```

- [ ] **Step 3: 調理時間バッジをInputScreenのカード上部に表示する**

`_card()` ウィジェットの呼び出し群の中で、モードトグルカードの直下（予算カードの前）に以下を追加：

```dart
                // 調理時間バッジ（プロフィール設定時のみ表示）
                if (UserProfileService().maxCookMinutes > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.timer_outlined, size: 14, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                '⏱ ${UserProfileService().maxCookMinutes}分以内',
                                style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (UserProfileService().allAvoidFoods.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.no_meals_outlined, size: 14, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  '除外 ${UserProfileService().allAvoidFoods.length}品',
                                  style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
```

- [ ] **Step 4: アナライズして確認**

```bash
flutter analyze lib/screens/input_screen.dart
```

期待出力: No errors

- [ ] **Step 5: コミット**

```bash
git add lib/screens/input_screen.dart
git commit -m "feat: load profile defaults in InputScreen and show cook time badge"
```

---

## Task 7: main.dart を完成させてビルドする

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: Task 3 で追加した変更が揃っているか確認する**

`lib/main.dart` が以下を含んでいることを確認：
- `import 'services/user_profile_service.dart';`
- `import 'screens/profile_screen.dart';`
- `import 'screens/onboarding_screen.dart';`
- `main()` に `await UserProfileService().initialize();`
- `_pages` に `const ProfileScreen()`
- BottomNav に `_navItem(5, ...)` のプロフィールタブ
- `_MainShellState.initState()` にオンボーディング表示ロジック

- [ ] **Step 2: 全体アナライズ**

```bash
cd /Users/040109_j/Desktop/claude_learn/kondate_app
flutter analyze lib/
```

期待出力: No errors（warningは許容）

- [ ] **Step 3: テストを実行**

```bash
flutter test
```

期待出力: All tests pass

- [ ] **Step 4: 実機ビルドして動作確認**

```bash
flutter run -d 00008110-001234382260401E
```

確認項目：
- [ ] 初回起動でオンボーディングが表示される
- [ ] 4ステップを進めて「はじめる」で閉じられる
- [ ] スキップで閉じられる
- [ ] 2回目起動でオンボーディングが表示されない
- [ ] プロフィールタブが表示される
- [ ] プロフィール設定が即時保存される
- [ ] InputScreenの性別・人数がプロフィールの値になっている
- [ ] 調理時間バッジが表示される（設定時）
- [ ] アレルギー除外品数バッジが表示される（設定時）

- [ ] **Step 5: 最終コミット**

```bash
git add lib/main.dart
git commit -m "feat: integrate profile onboarding and profile tab into app shell"
```

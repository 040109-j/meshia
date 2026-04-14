import 'package:flutter/material.dart';
import '../main.dart';
import '../models/fridge_item.dart';
import '../services/database_service.dart';
import '../services/subscription_service.dart';
import '../services/usage_service.dart';
import '../services/gemini_service.dart';
import '../services/user_profile_service.dart';
import 'swipe_screen.dart';
import 'paywall_screen.dart';
import 'plan_result_screen.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  double _budget = 1000;
  List<String> _selectedMoods = ['なんでもOK'];
  String _gender = '未回答';
  int _people = 1;
  int _planDays = 1;
  String _mealType = '夜飯のみ';
  bool _includeEatingOut = true;
  String _mode = 'swipe'; // 'swipe' or 'plan'
  bool _isPlanLoading = false;
  int _swipeCount = 5;
  String _keyword = '';
  final TextEditingController _keywordController = TextEditingController();
  final List<int> _countOptions = [3, 5, 8, 10];
  bool _useFridge = false;
  List<FridgeItem> _allFridgeItems = [];
  Set<int> _selectedFridgeIds = {};
  final DatabaseService _dbService = DatabaseService();

  final List<Map<String, String>> _moods = [
    {'label': 'がっつり肉', 'emoji': '🥩'},
    {'label': 'さっぱり系', 'emoji': '🥗'},
    {'label': '麺類', 'emoji': '🍜'},
    {'label': '和食', 'emoji': '🍱'},
    {'label': '洋食', 'emoji': '🍝'},
    {'label': '中華', 'emoji': '🥟'},
    {'label': 'なんでもOK', 'emoji': '✨'},
  ];

  final List<String> _genders = ['男性', '女性', '未回答'];
  final List<Map<String, String>> _mealTypes = [
    {'label': '夜飯のみ', 'emoji': '🌙'},
    {'label': '昼食のみ', 'emoji': '☀️'},
    {'label': '朝食のみ', 'emoji': '🌅'},
    {'label': '昼食・夜飯', 'emoji': '🌤'},
    {'label': '朝食・昼食', 'emoji': '🌞'},
    {'label': '3食すべて', 'emoji': '🍽'},
  ];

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

  Future<void> _loadFridgeItems() async {
    final items = await _dbService.getFridgeItems();
    if (mounted) setState(() => _allFridgeItems = items);
  }

  List<String> get _fridgeItemsForRequest {
    if (!_useFridge) return [];
    return _allFridgeItems
        .where((i) => i.id != null && _selectedFridgeIds.contains(i.id))
        .map((i) => i.name)
        .toList();
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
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
                  _buildKeywordField(),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // モード切替トグル
                _card(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'swipe',
                        label: Text('スワイプ'),
                        icon: Icon(Icons.swipe),
                      ),
                      ButtonSegment(
                        value: 'plan',
                        label: Text('プラン'),
                        icon: Icon(Icons.calendar_today),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (v) => setState(() => _mode = v.first),
                    style: ButtonStyle(
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        return states.contains(WidgetState.selected)
                            ? Colors.white
                            : AppColors.textSecondary;
                      }),
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        return states.contains(WidgetState.selected)
                            ? AppColors.primary
                            : Colors.transparent;
                      }),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // プロフィール設定バッジ
                if (UserProfileService().maxCookMinutes > 0 || UserProfileService().allAvoidFoods.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        if (UserProfileService().maxCookMinutes > 0)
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
                        if (UserProfileService().maxCookMinutes > 0 && UserProfileService().allAvoidFoods.isNotEmpty)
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

                // 予算
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel(_mode == 'plan' ? '食材購入予算（合計）' : '予算'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: AppColors.primary,
                                inactiveTrackColor: AppColors.primaryLight,
                                thumbColor: AppColors.primary,
                                overlayColor: AppColors.primary.withValues(alpha: 0.1),
                                trackHeight: 4,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0),
                              ),
                              child: Slider(
                                value: _budget,
                                min: 300,
                                max: 5000,
                                divisions: 47,
                                onChanged: (v) => setState(() => _budget = v),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '¥${_budget.toInt()}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 気分
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('気分（複数OK）'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _moods.map((mood) {
                          final label = mood['label']!;
                          final emoji = mood['emoji']!;
                          final selected = _selectedMoods.contains(label);
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (label == 'なんでもOK') {
                                  _selectedMoods = ['なんでもOK'];
                                } else {
                                  _selectedMoods.remove('なんでもOK');
                                  if (selected) {
                                    if (_selectedMoods.length > 1) _selectedMoods.remove(label);
                                  } else {
                                    _selectedMoods.add(label);
                                  }
                                }
                              });
                            },
                            child: AnimatedContainer(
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
                              child: Text(
                                '$emoji $label',
                                style: TextStyle(
                                  color: selected ? Colors.white : AppColors.textPrimary,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                  fontSize: 14,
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

                // 性別・人数（横並び）
                Row(
                  children: [
                    Expanded(
                      child: _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionLabel('性別'),
                            const SizedBox(height: 12),
                            Column(
                              children: _genders.map((g) {
                                final selected = _gender == g;
                                return GestureDetector(
                                  onTap: () => setState(() => _gender = g),
                                  child: Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.primaryLight : AppColors.background,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        g,
                                        style: TextStyle(
                                          color: selected ? AppColors.primary : AppColors.textSecondary,
                                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionLabel('何人暮らし'),
                            const SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 6,
                              mainAxisSpacing: 6,
                              childAspectRatio: 1.6,
                              children: [1, 2, 3, 4].map((n) {
                                final selected = _people == n;
                                return GestureDetector(
                                  onTap: () => setState(() => _people = n),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.primaryLight : AppColors.background,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$n人',
                                        style: TextStyle(
                                          color: selected ? AppColors.primary : AppColors.textSecondary,
                                          fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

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

                const SizedBox(height: 12),

                // 食事タイプ
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('食事タイプ'),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 2.0,
                        children: _mealTypes.map((m) {
                          final label = m['label']!;
                          final emoji = m['emoji']!;
                          final selected = _mealType == label;
                          return GestureDetector(
                            onTap: () => setState(() => _mealType = label),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                color: selected ? AppColors.primaryLight : AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: selected ? AppColors.primary : Colors.transparent,
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(emoji, style: const TextStyle(fontSize: 14)),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: selected ? AppColors.primary : AppColors.textSecondary,
                                        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                      textAlign: TextAlign.center,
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

                const SizedBox(height: 12),

                // 冷蔵庫の食材を使う（プレミアム機能）
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _useFridge
                                  ? AppColors.primaryLight
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text('🧊', style: TextStyle(fontSize: 20)),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      '冷蔵庫の食材を使う',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (!SubscriptionService().isPremium)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'PRO',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  _useFridge
                                      ? '${_selectedFridgeIds.length}品の食材を優先使用'
                                      : '冷蔵庫の食材を献立に反映します',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _useFridge,
                            onChanged: (v) async {
                              if (v && !SubscriptionService().isPremium) {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PaywallScreen(
                                      reason: '冷蔵庫の食材を使った献立提案はプレミアム限定です。',
                                    ),
                                  ),
                                );
                                setState(() {});
                                return;
                              }
                              if (v) {
                                final freshItems = await _dbService.getFridgeItems();
                                if (!mounted) return;
                                if (freshItems.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('冷蔵庫に食材が登録されていません。冷蔵庫タブから追加してください。'),
                                      backgroundColor: AppColors.primary,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  );
                                  return;
                                }
                                setState(() {
                                  _allFridgeItems = freshItems;
                                  _useFridge = true;
                                  _selectedFridgeIds = freshItems
                                      .where((i) => i.id != null)
                                      .map((i) => i.id!)
                                      .toSet();
                                });
                              } else {
                                setState(() {
                                  _useFridge = false;
                                  _selectedFridgeIds = {};
                                });
                              }
                            },
                            activeThumbColor: AppColors.primary,
                            activeTrackColor: AppColors.primaryLight,
                          ),
                        ],
                      ),
                      if (_useFridge && _allFridgeItems.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Divider(height: 1, color: AppColors.divider),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _showFridgeDetailSheet(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '詳細設定（使用する食材を選ぶ）',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 外食を含むか（スワイプモードのみ表示）
                if (_mode == 'swipe')
                _card(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _includeEatingOut
                              ? AppColors.secondaryLight
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            '🍜',
                            style: TextStyle(
                              fontSize: 20,
                              color: _includeEatingOut
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '外食を含む',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              _includeEatingOut
                                  ? '現在地周辺の飲食店も提案します'
                                  : '自炊のみ提案します',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _includeEatingOut,
                        onChanged: (v) => setState(() => _includeEatingOut = v),
                        activeThumbColor: AppColors.secondary,
                        activeTrackColor: AppColors.secondaryLight,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 提案ボタン
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(100),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _isPlanLoading ? null : () => _onSubmit(),
                    child: _isPlanLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _mode == 'plan' ? 'プランを生成する ✨' : '献立を提案してもらう ✨',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshFridgeItems() async {
    final freshItems = await _dbService.getFridgeItems();
    if (!mounted) return;
    final newIds = freshItems.where((i) => i.id != null).map((i) => i.id!).toSet();
    // 新たに追加された食材は自動的に選択状態にする
    final addedIds = newIds.difference(_allFridgeItems.where((i) => i.id != null).map((i) => i.id!).toSet());
    setState(() {
      _allFridgeItems = freshItems;
      _selectedFridgeIds = _selectedFridgeIds.union(addedIds);
    });
  }

  void _showFridgeDetailSheet() {
    _refreshFridgeItems();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.6,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              expand: false,
              builder: (context, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '使用する食材を選択',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                _selectedFridgeIds = _allFridgeItems
                                    .where((i) => i.id != null)
                                    .map((i) => i.id!)
                                    .toSet();
                              });
                              setState(() {});
                            },
                            child: const Text('すべて選択', style: TextStyle(color: AppColors.primary)),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: _allFridgeItems.length,
                        itemBuilder: (context, index) {
                          final item = _allFridgeItems[index];
                          final isSelected = item.id != null && _selectedFridgeIds.contains(item.id);
                          return CheckboxListTile(
                            value: isSelected,
                            onChanged: (v) {
                              setSheetState(() {
                                if (v == true && item.id != null) {
                                  _selectedFridgeIds.add(item.id!);
                                } else if (item.id != null) {
                                  _selectedFridgeIds.remove(item.id);
                                }
                              });
                              setState(() {});
                            },
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            activeColor: AppColors.primary,
                            checkColor: Colors.white,
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100),
                            ),
                            elevation: 0,
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            '${_selectedFridgeIds.length}品を使用する',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _onSubmit() async {
    // 冷蔵庫ONの場合、送信前に最新食材を反映
    if (_useFridge) await _refreshFridgeItems();

    if (_mode == 'swipe') {
      if (_keyword.isNotEmpty && !SubscriptionService().isPremium) {
        final canUse = await UsageService().canUseKeywordToday();
        if (!canUse) {
          if (!mounted) return;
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
        } else {
          // キーワードを使用する前にカウントを消費（戻る操作でリセットされないよう）
          await UsageService().incrementKeyword();
        }
      }

      if (!mounted) return;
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
            fridgeItems: _fridgeItemsForRequest,
          ),
        ),
      );
      return;
    }

    // プランモード
    setState(() => _isPlanLoading = true);
    try {
      // 無料ユーザーの利用回数チェック
      if (!SubscriptionService().isPremium) {
        final canUse = await UsageService().canUseToday();
        if (!canUse && mounted) {
          final upgraded = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => const PaywallScreen(
                reason: '本日の無料利用回数（3回）に達しました。\nプレミアムで無制限に提案を受けられます。',
              ),
            ),
          );
          if (!mounted) return;
          if (upgraded != true) return;
        }
      }

      final plan = await GeminiService().getPlan(
        shoppingBudget: _budget.toInt(),
        days: _planDays,
        mealType: _mealType,
        moods: _selectedMoods,
        gender: _gender,
        people: _people,
        fridgeItems: _fridgeItemsForRequest,
      );
      // API成功後にカウント（エラー時のリトライで消費されないよう）
      if (!SubscriptionService().isPremium) {
        await UsageService().increment();
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlanResultScreen(
            budget: _budget.toInt(),
            days: _planDays,
            mealType: _mealType,
            moods: _selectedMoods,
            gender: _gender,
            people: _people,
            initialPlan: plan,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('プランの生成に失敗しました。もう一度お試しください。')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPlanLoading = false);
    }
  }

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

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.3,
      ),
    );
  }
}

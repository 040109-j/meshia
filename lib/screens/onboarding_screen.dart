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
    final label = _maxCookMinutes == 0 ? '制限なし' : '$_maxCookMinutes分以内';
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
                if (selected) {
                  _selectedAllergens.remove(a);
                } else {
                  _selectedAllergens.add(a);
                }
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
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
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
          decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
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

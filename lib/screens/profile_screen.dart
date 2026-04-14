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
    final cookLabel = _maxCookMinutes == 0 ? '制限なし' : '$_maxCookMinutes分以内';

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
                                if (selected) {
                                  _selectedAllergens.remove(a);
                                } else {
                                  _selectedAllergens.add(a);
                                }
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

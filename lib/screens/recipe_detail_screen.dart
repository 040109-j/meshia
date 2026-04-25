import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/meal.dart';
import '../main.dart';
import '../services/database_service.dart';
import '../services/subscription_service.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Meal meal;

  const RecipeDetailScreen({super.key, required this.meal});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  final Set<String> _selectedLeftovers = {};

  void _shareRecipe() {
    final meal = widget.meal;
    final buffer = StringBuffer();
    buffer.writeln('🍳 ${meal.name} のレシピ\n');
    buffer.writeln('約¥${meal.cost} / ${meal.cookTime.isNotEmpty ? meal.cookTime : "?"}');
    buffer.writeln('\n${meal.summary}\n');
    if (meal.ingredients.isNotEmpty) {
      buffer.writeln('【食材】');
      for (final i in meal.ingredients) {
        buffer.writeln('・$i');
      }
    }
    if (meal.steps.isNotEmpty) {
      buffer.writeln('\n【作り方】');
      for (int i = 0; i < meal.steps.length; i++) {
        buffer.writeln('${i + 1}. ${meal.steps[i]}');
      }
    }
    buffer.writeln('\n#自炊 #レシピ #一人暮らし');

    Share.share(buffer.toString());
  }

  Future<void> _addLeftoversToFridge() async {
    if (_selectedLeftovers.isEmpty) return;
    final db = DatabaseService();
    for (final name in _selectedLeftovers) {
      await db.addFridgeItem(name);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedLeftovers.length}品を冷蔵庫に追加しました'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    setState(() => _selectedLeftovers.clear());
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    final isPremium = SubscriptionService().isPremium;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.share),
                onPressed: _shareRecipe,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                meal.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Container(color: AppColors.primary),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 基本情報
                  Row(
                    children: [
                      _infoChip(Icons.savings_outlined, '約${meal.cost}円',
                          AppColors.primary),
                      const SizedBox(width: 8),
                      if (meal.cookTime.isNotEmpty)
                        _infoChip(Icons.timer, meal.cookTime,
                            AppColors.secondary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    meal.summary,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),

                  // 食材
                  if (meal.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _sectionTitle('食材'),
                    const SizedBox(height: 12),
                    ...meal.ingredients.map(
                      (i) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.circle,
                                size: 8, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Text(i, style: const TextStyle(fontSize: 15)),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // 作り方
                  if (meal.steps.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _sectionTitle('作り方'),
                    const SizedBox(height: 12),
                    ...meal.steps.asMap().entries.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${e.key + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      e.value,
                                      style: const TextStyle(
                                          fontSize: 15, height: 1.5),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],

                  // 栄養成分
                  if (meal.nutrition != null) ...[
                    const SizedBox(height: 24),
                    _buildNutritionSection(meal.nutrition!),
                  ],

                  // 余り食材 → 冷蔵庫（プレミアムのみ）
                  if (isPremium && meal.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 32),
                    _buildLeftoverSection(),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionSection(Nutrition nutrition) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('栄養成分（1人前・推定値）'),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${nutrition.calories}',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  'kcal',
                  style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 8),
          _nutritionRow('タンパク質', '${nutrition.protein.toStringAsFixed(1)} g'),
          const SizedBox(height: 6),
          _nutritionRow('糖質', '${nutrition.carbs.toStringAsFixed(1)} g'),
          const SizedBox(height: 6),
          _nutritionRow('脂質', '${nutrition.fat.toStringAsFixed(1)} g'),
          const SizedBox(height: 6),
          _nutritionRow('食物繊維', '${nutrition.fiber.toStringAsFixed(1)} g'),
          const SizedBox(height: 6),
          _nutritionRow('食塩相当量', '${(nutrition.sodium / 1000).toStringAsFixed(1)} g'),
        ],
      ),
    );
  }

  Widget _nutritionRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _buildLeftoverSection() {
    final ingredients = widget.meal.ingredients;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.kitchen_outlined, size: 18, color: AppColors.secondary),
              SizedBox(width: 8),
              Text(
                '余った食材を冷蔵庫に保存',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '余った食材を選んで冷蔵庫に追加。次回の提案で優先的に使います。',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          ...ingredients.map((name) {
            final selected = _selectedLeftovers.contains(name);
            return CheckboxListTile(
              value: selected,
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selectedLeftovers.add(name);
                } else {
                  _selectedLeftovers.remove(name);
                }
              }),
              title: Text(name, style: const TextStyle(fontSize: 14)),
              activeColor: AppColors.secondary,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            );
          }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedLeftovers.isEmpty ? null : _addLeftoversToFridge,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.divider,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                _selectedLeftovers.isEmpty
                    ? '食材を選んでください'
                    : '${_selectedLeftovers.length}品を冷蔵庫に追加',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

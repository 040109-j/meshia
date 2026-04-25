import 'package:flutter/material.dart';
import '../main.dart';
import '../models/meal.dart';
import '../models/meal_plan.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../widgets/text_input_dialog.dart';
import 'shopping_list_screen.dart';
import 'recipe_detail_screen.dart';
import '../widgets/nutrition_chip.dart';

class PlanResultScreen extends StatefulWidget {
  final int budget;
  final int days;
  final String mealType;
  final List<String> moods;
  final String gender;
  final int people;
  final MealPlan initialPlan;

  const PlanResultScreen({
    super.key,
    required this.budget,
    required this.days,
    required this.mealType,
    required this.moods,
    required this.gender,
    required this.people,
    required this.initialPlan,
  });

  @override
  State<PlanResultScreen> createState() => _PlanResultScreenState();
}

class _PlanResultScreenState extends State<PlanResultScreen> {
  late MealPlan _plan;
  bool _isLoading = false;
  bool _shoppingListExpanded = true;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
  }

  Future<void> _regenerate() async {
    setState(() => _isLoading = true);
    try {
      final newPlan = await GeminiService().getPlan(
        shoppingBudget: widget.budget,
        days: widget.days,
        mealType: widget.mealType,
        moods: widget.moods,
        gender: widget.gender,
        people: widget.people,
      );
      setState(() {
        _plan = newPlan;
        _shoppingListExpanded = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('プランの再生成に失敗しました。もう一度お試しください。')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
        .savePlan(
          _plan,
          widget.budget,
          widget.days,
          finalTitle,
          mealType: widget.mealType,
          moods: widget.moods,
          gender: widget.gender,
          people: widget.people,
        )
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

  Widget _buildNameDialog(BuildContext ctx, String defaultTitle) {
    return TextInputDialog(
      title: 'プランに名前をつける',
      defaultValue: defaultTitle,
      hintText: 'プラン名',
      confirmLabel: '保存',
    );
  }

  @override
  Widget build(BuildContext context) {
    final budget = widget.budget;
    final cost = _plan.totalShoppingCost;
    final ratio = (cost / budget).clamp(0.0, 1.0);
    final overBudget = cost > budget;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('提案されたプラン'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: AppColors.divider),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('新しいプランを生成中...', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      // 予算バー
                      _buildBudgetBar(cost, budget, ratio, overBudget),
                      const SizedBox(height: 16),

                      // 買い物リスト（折りたたみ）
                      _buildShoppingSection(),
                      const SizedBox(height: 16),

                      // Day別料理リスト
                      ..._buildDayMeals(),
                    ],
                  ),
                ),

                // 下部ボタン
                _buildBottomButtons(),
              ],
            ),
    );
  }

  Widget _buildBudgetBar(int cost, int budget, double ratio, bool overBudget) {
    final barColor = overBudget ? AppColors.danger : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '食材購入合計',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '¥$cost',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: overBudget ? AppColors.danger : AppColors.primary,
                      ),
                    ),
                    TextSpan(
                      text: ' / ¥$budget',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: AppColors.divider,
              color: barColor,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            overBudget
                ? '予算を¥${cost - budget}オーバーしています'
                : '予算まであと¥${budget - cost}',
            style: TextStyle(
              fontSize: 12,
              color: overBudget ? AppColors.danger : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShoppingSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _shoppingListExpanded = !_shoppingListExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '買うもの',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${_plan.shoppingList.length}品',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _shoppingListExpanded ? Icons.expand_less : Icons.expand_more,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_shoppingListExpanded)
            Column(
              children: [
                Divider(height: 1, color: AppColors.divider),
                ..._plan.shoppingList.asMap().entries.map((entry) {
                  final item = entry.value;
                  final isLast = entry.key == _plan.shoppingList.length - 1;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name,
                                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                                  if (item.unit.isNotEmpty)
                                    Text(item.unit,
                                        style: const TextStyle(
                                            fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            if (item.usedInDays.length > 1)
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Day${item.usedInDays.join('/')}',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.secondary,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            Text(
                              '¥${item.price}',
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      if (!isLast)
                        Divider(height: 1, indent: 16, color: AppColors.divider),
                    ],
                  );
                }),
                const SizedBox(height: 8),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _buildDayMeals() {
    final days = _plan.meals.map((m) => m.day).toSet().toList()..sort();
    return days.expand((day) {
      final dayMeals = _plan.meals.where((m) => m.day == day).toList();
      return <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Text(
            'Day $day',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ...dayMeals.map((meal) => _buildMealCard(meal)),
        const SizedBox(height: 8),
      ];
    }).toList();
  }

  Widget _buildMealCard(Meal meal) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RecipeDetailScreen(meal: meal)),
      ),
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meal.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (meal.cookTime.isNotEmpty) ...[
                const Icon(Icons.timer_outlined, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Text(
                  meal.cookTime,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
          if (meal.summary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              meal.summary,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          if (meal.nutrition != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: NutritionChip(nutrition: meal.nutrition!),
            ),
          ],
          if (meal.sharedIngredientsNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.recycling, size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meal.sharedIngredientsNote,
                    style: const TextStyle(fontSize: 12, color: AppColors.secondary),
                  ),
                ),
              ],
            ),
          ],
          if (meal.ingredientDetails.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: meal.ingredientDetails.map((ing) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ing.name,
                  style: const TextStyle(fontSize: 11, color: AppColors.primary),
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    ),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                side: BorderSide(color: AppColors.divider),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _isLoading ? null : _regenerate,
              child: const Text('別のプランを提案', style: TextStyle(fontSize: 14)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _isLoading ? null : _decidePlan,
              child: const Text('このプランで決定 ✓',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

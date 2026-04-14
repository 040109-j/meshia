import 'package:flutter/material.dart';
import '../main.dart';
import '../models/meal.dart';
import '../models/meal_plan.dart';
import 'shopping_list_screen.dart';
import '../services/gemini_service.dart';
import 'plan_result_screen.dart';
import 'recipe_detail_screen.dart';

// 買い物リストの折りたたみ状態を管理するため StatefulWidget を使用
class SavedPlanDetailScreen extends StatefulWidget {
  final SavedPlan savedPlan;

  const SavedPlanDetailScreen({super.key, required this.savedPlan});

  @override
  State<SavedPlanDetailScreen> createState() => _SavedPlanDetailScreenState();
}

class _SavedPlanDetailScreenState extends State<SavedPlanDetailScreen> {
  bool _shoppingListExpanded = true;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.savedPlan.plan;
    final budget = widget.savedPlan.budget;
    final cost = widget.savedPlan.totalCost;
    final ratio = (cost / budget).clamp(0.0, 1.0);
    final overBudget = cost > budget;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(widget.savedPlan.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: AppColors.divider),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _buildBudgetBar(cost, budget, ratio, overBudget),
                const SizedBox(height: 16),
                _buildShoppingSection(plan),
                const SizedBox(height: 16),
                ..._buildDayMeals(plan),
              ],
            ),
          ),
          _buildBottomButton(plan),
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

  Widget _buildShoppingSection(MealPlan plan) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                setState(() => _shoppingListExpanded = !_shoppingListExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '買うもの',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${plan.shoppingList.length}品',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _shoppingListExpanded
                        ? Icons.expand_less
                        : Icons.expand_more,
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
                ...plan.shoppingList.asMap().entries.map((entry) {
                  final item = entry.value;
                  final isLast = entry.key == plan.shoppingList.length - 1;
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.name,
                                      style: const TextStyle(
                                          fontSize: 14,
                                          color: AppColors.textPrimary)),
                                  if (item.unit.isNotEmpty)
                                    Text(item.unit,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            if (item.usedInDays.length > 1)
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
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

  List<Widget> _buildDayMeals(MealPlan plan) {
    final days = plan.meals.map((m) => m.day).toSet().toList()..sort();
    return days.expand((day) {
      final dayMeals = plan.meals.where((m) => m.day == day).toList();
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
                const Icon(Icons.timer_outlined,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Text(
                  meal.cookTime,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
          if (meal.summary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              meal.summary,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          if (meal.sharedIngredientsNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.recycling,
                    size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meal.sharedIngredientsNote,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.secondary),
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
              children: meal.ingredientDetails
                  .map((ing) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ing.name,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.primary),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    ),
    );
  }

  Future<void> _regenerate() async {
    final mealType = widget.savedPlan.mealType;
    final moods = widget.savedPlan.moods;
    final gender = widget.savedPlan.gender;
    final people = widget.savedPlan.people;
    if (mealType == null || moods == null || gender == null || people == null) return;
    setState(() => _isLoading = true);
    try {
      final newPlan = await GeminiService().getPlan(
        shoppingBudget: widget.savedPlan.budget,
        days: widget.savedPlan.days,
        mealType: mealType,
        moods: moods,
        gender: gender,
        people: people,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlanResultScreen(
            budget: widget.savedPlan.budget,
            days: widget.savedPlan.days,
            mealType: mealType,
            moods: moods,
            gender: gender,
            people: people,
            initialPlan: newPlan,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('再生成に失敗しました。もう一度お試しください。')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBottomButton(MealPlan plan) {
    final canRegenerate = widget.savedPlan.mealType != null &&
        widget.savedPlan.moods != null &&
        widget.savedPlan.gender != null &&
        widget.savedPlan.people != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : Row(
              children: [
                if (canRegenerate) ...[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: BorderSide(color: AppColors.divider),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isLoading ? null : _regenerate,
                      child: const Text('再生成', style: TextStyle(fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: canRegenerate ? 2 : 1,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ShoppingListScreen(
                                  meals: plan.meals,
                                  shoppingList: plan.shoppingList,
                                ),
                              ),
                            ),
                    child: const Text(
                      '買い物リストへ →',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

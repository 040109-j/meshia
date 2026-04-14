import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/meal.dart';
import '../services/database_service.dart';
import '../services/subscription_service.dart';
import '../config.dart';
import '../main.dart';
import '../widgets/ad_banner_widget.dart';
import 'recipe_detail_screen.dart';
import 'shopping_list_screen.dart';
import 'paywall_screen.dart';

class LikedScreen extends StatefulWidget {
  final List<Meal>? meals;

  const LikedScreen({super.key, this.meals});

  @override
  State<LikedScreen> createState() => _LikedScreenState();
}

class _LikedScreenState extends State<LikedScreen> {
  final DatabaseService _dbService = DatabaseService();
  List<Meal> _meals = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.meals != null) {
      _meals = widget.meals!;
      _loading = false;
    } else {
      _loadFromDb();
    }
  }

  Future<void> _loadFromDb() async {
    final meals = await _dbService.getLikedMeals();
    setState(() {
      _meals = meals;
      _loading = false;
    });
  }

  Future<void> _deleteMeal(Meal meal) async {
    await _dbService.deleteLikedMeal(meal.name);
    setState(() => _meals.removeWhere((m) => m.name == meal.name));
  }

  void _shareMeals() {
    final buffer = StringBuffer();
    buffer.writeln('🍽 今週の献立が決まりました！\n');
    for (final meal in _meals) {
      final icon = meal.type == '自炊' ? '🍳' : '🍜';
      final tag = meal.type == '自炊' ? '自炊' : '外食';
      buffer.writeln('$icon ${meal.name}（$tag） ¥${meal.cost}');
    }
    final total = _meals.fold(0, (sum, m) => sum + m.cost);
    buffer.writeln('\n合計: ¥$total');
    buffer.writeln('\n#献立 #一人暮らし #今日の献立');

    Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('いいね！した献立（${_meals.length}件）'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          if (_meals.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareMeals,
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _meals.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.favorite_border, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'いいね！した献立がありません',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // 無料ユーザー: 件数制限バナー
                    if (!SubscriptionService().isPremium && _meals.length >= freeLikedMealsLimit)
                      GestureDetector(
                        onTap: () async {
                          final upgraded = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PaywallScreen(
                                reason: 'いいね保存が上限（10件）に達しました。\nプレミアムで無制限に保存できます。',
                              ),
                            ),
                          );
                          if (upgraded == true && mounted) setState(() {});
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          color: AppColors.primary.withValues(alpha: 0.08),
                          child: Row(
                            children: [
                              const Icon(Icons.lock_outline, size: 16, color: AppColors.primary),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  '保存上限10件に達しました。プレミアムで無制限保存 →',
                                  style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // 広告バナー（無料ユーザーのみ）
                    const AdBannerWidget(),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        itemCount: _meals.length,
                        itemBuilder: (context, index) {
                          final meal = _meals[index];
                          final isJapanese = meal.type == '自炊';
                          return Container(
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
                              child: Dismissible(
                                key: Key(meal.name + index.toString()),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade400,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  child: const Icon(Icons.delete, color: Colors.white),
                                ),
                                onDismissed: (_) => _deleteMeal(meal),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    leading: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isJapanese
                                            ? AppColors.primaryLight
                                            : AppColors.secondaryLight,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isJapanese ? Icons.restaurant : Icons.store,
                                        color: isJapanese
                                            ? AppColors.primary
                                            : AppColors.secondary,
                                      ),
                                    ),
                                    title: Text(
                                      meal.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(
                                          meal.summary,
                                          style: const TextStyle(
                                              fontSize: 13, color: Colors.grey),
                                        ),
                                        const SizedBox(height: 4),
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
                                        const SizedBox(height: 4),
                                        Text(
                                          '約${meal.cost}円',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: isJapanese
                                        ? const Icon(Icons.chevron_right,
                                            color: Colors.grey)
                                        : null,
                                    onTap: isJapanese
                                        ? () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    RecipeDetailScreen(meal: meal),
                                              ),
                                            )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // 買い物リストボタン
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                          icon: const Icon(Icons.shopping_cart),
                          label: const Text(
                            '買い物リスト・予算を作成',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ShoppingListScreen(meals: _meals),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

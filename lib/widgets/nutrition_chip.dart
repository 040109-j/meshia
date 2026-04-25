import 'package:flutter/material.dart';
import '../models/meal.dart';
import '../theme/app_colors.dart';

/// スワイプカード・プラン結果画面で at-a-glance に栄養情報を表示するチップ。
///
/// カロリーを主表示し、オプションでタンパク質も出す（狭い領域向け）。
/// 2026-04-19 クリエイティブ部門ブリーフより。
class NutritionChip extends StatelessWidget {
  final Nutrition nutrition;
  final bool showProtein;

  /// 背景・文字色を白系に反転（濃色カード上で使う用）
  final bool onDark;

  const NutritionChip({
    super.key,
    required this.nutrition,
    this.showProtein = false,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = onDark
        ? Colors.white.withValues(alpha: 0.22)
        : AppColors.primaryLight;
    final fg = onDark ? Colors.white : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            '${nutrition.calories} kcal',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: -0.2,
            ),
          ),
          if (showProtein && nutrition.protein > 0) ...[
            const SizedBox(width: 8),
            Container(
              width: 1,
              height: 10,
              color: fg.withValues(alpha: 0.35),
            ),
            const SizedBox(width: 8),
            Text(
              'P ${nutrition.protein.toStringAsFixed(0)}g',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

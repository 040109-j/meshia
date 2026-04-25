import 'package:flutter/material.dart';

export 'app_colors.dart';

/// 間隔・角丸・シャドウのデザイントークン
///
/// 2026-04-19 Warm Minimal 方針。
/// See: `.company/creative/briefs/2026-04-19-kondate-ui-modernization.md`
class AppSpacing {
  // Padding
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16; // 基本
  static const double lg = 20; // 画面パディング
  static const double xl = 24; // セクション間
  static const double xxl = 32;

  // Radius
  static const double radiusSm = 8;
  static const double radiusMd = 14; // ボタン
  static const double radiusLg = 20; // カード
  static const double radiusXl = 28;
}

class AppShadows {
  /// Warm Minimal 標準シャドウ（1段階のみ）
  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x14E27D5A), // primary 8%
      blurRadius: 24,
      offset: Offset(0, 4),
    ),
  ];

  /// カード用の軽いシャドウ
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0F2A1F1A), // textPrimary 6%
      blurRadius: 16,
      offset: Offset(0, 2),
    ),
  ];

  static List<BoxShadow> tinted(Color color, {double opacity = 0.08}) => [
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 24,
          offset: const Offset(0, 4),
        ),
      ];
}


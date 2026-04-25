import 'package:flutter/material.dart';

/// 献立アプリのブランドカラーパレット
///
/// 2026-04-19 承認: 方針 Warm Minimal / カラー C2 テラコッタ
/// See: `.company/creative/briefs/2026-04-19-kondate-ui-modernization.md`
class AppColors {
  // --- Primary (terracotta) ---
  static const primary        = Color(0xFFE27D5A); // テラコッタ（ブランドカラー）
  static const primaryDark    = Color(0xFFC46544); // プレス/ホバー
  static const primaryLight   = Color(0xFFFFE9DF); // チップ・薄い背景
  static const primarySoft    = Color(0xFFFFB088); // サンセットグラデーション開始色

  // --- Secondary (外食カード用、既存踏襲) ---
  static const secondary      = Color(0xFF6C63FF); // パープル
  static const secondaryLight = Color(0xFFEEEDFF);

  // --- Accent / Premium ---
  static const accent         = Color(0xFFD4A574); // ゴールドブラウン（プレミアム）
  static const premium        = Color(0xFFD4A574); // alias

  // --- Surfaces ---
  static const background     = Color(0xFFFFFBF5); // アイボリー
  static const surface        = Color(0xFFFFFFFF); // カード白

  // --- Text ---
  static const textPrimary    = Color(0xFF2A1F1A); // 暖色寄りブラック
  static const textSecondary  = Color(0xFF6B5D55); // 暖色寄りグレー
  static const textMuted      = Color(0xFF9B8E85);

  // --- UI ---
  static const divider        = Color(0xFFEFE6DD);
  static const success        = Color(0xFF6BAF8A); // ハーブグリーン
  static const danger         = Color(0xFFD85A4A); // 温かみのある赤（primaryと十分な差）

  // --- Gradients ---
  static const List<Color> primaryGradient = [primarySoft, primary];
  static const List<Color> secondaryGradient = [Color(0xFF9B8FFF), secondary];
}

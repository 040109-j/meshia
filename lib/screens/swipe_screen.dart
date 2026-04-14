import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../models/meal.dart';
import '../config.dart';
import '../main.dart';
import '../services/gemini_service.dart';
import '../services/database_service.dart';
import '../services/usage_service.dart';
import '../services/subscription_service.dart';
import 'recipe_detail_screen.dart';
import 'liked_screen.dart';
import 'paywall_screen.dart';

class SwipeScreen extends StatefulWidget {
  final int budget;
  final List<String> moods;
  final String gender;
  final int people;
  final int count;
  final String mealType;
  final bool includeEatingOut;
  final String? keyword;
  final List<String> fridgeItems;

  const SwipeScreen({
    super.key,
    required this.budget,
    required this.moods,
    required this.gender,
    required this.people,
    this.count = 5,
    required this.mealType,
    this.includeEatingOut = true,
    this.keyword,
    this.fridgeItems = const [],
  });

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  final GeminiService _gemini = GeminiService();
  final CardSwiperController _controller = CardSwiperController();
  final DatabaseService _dbService = DatabaseService();
  List<Meal> _meals = [];
  final List<Meal> _likedMeals = [];
  int _initialLikedCount = 0; // セッション開始時点のDB保存済みいいね件数
  bool _loading = true;
  String? _error;
  String? _nearbyArea;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // 無料ユーザー: セッション開始時点のいいね件数を取得
    if (!SubscriptionService().isPremium) {
      final saved = await _dbService.getLikedMeals();
      if (mounted) setState(() => _initialLikedCount = saved.length);
    }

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
        if (upgraded != true) {
          Navigator.pop(context);
          return;
        }
      }
    }
    if (widget.includeEatingOut) {
      _nearbyArea = await _fetchNearbyArea();
    }
    _fetchMeals();
  }

  Future<String?> _fetchNearbyArea() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = [p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        return parts.isNotEmpty ? parts.join('') : null;
      }
    } catch (_) {}
    return null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _fetchMeals() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meals = await _gemini.getKondate(
        budget: widget.budget,
        moods: widget.moods,
        gender: widget.gender,
        people: widget.people,
        count: widget.count,
        mealType: widget.mealType,
        includeEatingOut: widget.includeEatingOut,
        nearbyArea: _nearbyArea,
        keyword: widget.keyword,
        fridgeItems: widget.fridgeItems,
      );
      // API成功後にカウント（エラー時のリトライで消費されないよう）
      if (!SubscriptionService().isPremium) {
        await UsageService().increment();
        if (widget.keyword != null && widget.keyword!.isNotEmpty) {
          await UsageService().incrementKeyword();
        }
      }
      if (!mounted) return;
      setState(() {
        _meals = meals;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'エラー: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('献立を選ぼう'),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          if (_likedMeals.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LikedScreen(meals: _likedMeals),
                  ),
                );
              },
              icon: const Icon(Icons.favorite, color: AppColors.textPrimary, size: 18),
              label: Text(
                '${_likedMeals.length}件',
                style: const TextStyle(color: AppColors.textPrimary),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('献立を考えています...', style: TextStyle(fontSize: 16)),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _fetchMeals,
                          child: const Text('もう一度試す'),
                        ),
                      ],
                    ),
                  ),
                )
          : _meals.isEmpty
              ? const Center(child: Text('提案が見つかりませんでした'))
              : Column(
                  children: [
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _hintChip(Icons.close, Colors.red, 'スキップ'),
                          _hintChip(Icons.favorite, Colors.green, 'いいね！'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: CardSwiper(
                        controller: _controller,
                        cardsCount: _meals.length,
                        onSwipe: (prev, current, direction) {
                          if (!mounted) return true;
                          if (direction == CardSwiperDirection.right) {
                            final meal = _meals[prev];
                            // 無料ユーザーの上限チェック
                            if (!SubscriptionService().isPremium &&
                                _initialLikedCount + _likedMeals.length >= freeLikedMealsLimit) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('保存上限（10件）に達しました。プレミアムで無制限保存できます。'),
                                  backgroundColor: AppColors.primary,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  action: SnackBarAction(
                                    label: 'アップグレード',
                                    textColor: Colors.white,
                                    onPressed: () {
                                      Navigator.push(context, MaterialPageRoute(
                                        builder: (_) => const PaywallScreen(
                                          reason: 'いいね保存が上限（10件）に達しました。\nプレミアムで無制限に保存できます。',
                                        ),
                                      ));
                                    },
                                  ),
                                ),
                              );
                              return true;
                            }
                            setState(() => _likedMeals.add(meal));
                            unawaited(_dbService.saveLikedMeal(meal));
                          }
                          return true;
                        },
                        onEnd: () {
                          if (_likedMeals.isNotEmpty) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LikedScreen(meals: _likedMeals),
                              ),
                            );
                          }
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        cardBuilder: (context, index, _, __) {
                          return _buildCard(_meals[index]);
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _actionButton(
                            Icons.close,
                            Colors.red.shade100,
                            Colors.red,
                            () => _controller.swipe(CardSwiperDirection.left),
                          ),
                          const SizedBox(width: 32),
                          _actionButton(
                            Icons.favorite,
                            Colors.green.shade100,
                            Colors.green,
                            () => _controller.swipe(CardSwiperDirection.right),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildCard(Meal meal) {
    final isJapanese = meal.type == '自炊';

    // meal_slot による色分け
    final List<Color> gradientColors;
    if (meal.mealSlot == '朝食') {
      gradientColors = [const Color(0xFFFFB347), const Color(0xFFFFD23F)];
    } else if (meal.mealSlot == '昼食') {
      gradientColors = [const Color(0xFF4A9EFF), const Color(0xFF357ABD)];
    } else if (meal.mealSlot == '夕食') {
      gradientColors = [const Color(0xFF9B8FFF), AppColors.secondary];
    } else {
      gradientColors = isJapanese
          ? [const Color(0xFFFF7A50), AppColors.primary]
          : [const Color(0xFF9B8FFF), AppColors.secondary];
    }
    final cardColor = gradientColors.last;

    return GestureDetector(
      onTap: () {
        if (isJapanese) {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => RecipeDetailScreen(meal: meal),
          ));
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: cardColor.withValues(alpha: 0.2),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _tag(isJapanese ? '🍳 自炊' : '🍜 外食'),
                      if (meal.mealSlot.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _tag(_mealSlotLabel(meal.mealSlot)),
                      ],
                      if (meal.cookTime.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _tag('⏱ ${meal.cookTime}'),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    meal.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '¥${meal.cost}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.summary,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                    if (isJapanese && meal.ingredients.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        '食材',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: meal.ingredients.take(5).map((i) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(i, style: const TextStyle(fontSize: 12, color: AppColors.primary)),
                        )).toList(),
                      ),
                    ],
                    const Spacer(),
                    if (isJapanese)
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.touch_app_outlined, size: 14, color: AppColors.textSecondary),
                            SizedBox(width: 4),
                            Text('タップでレシピを見る', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _mealSlotLabel(String slot) {
    switch (slot) {
      case '朝食': return '🌅 朝食';
      case '昼食': return '☀️ 昼食';
      case '夕食': return '🌙 夕食';
      default: return slot;
    }
  }

  Widget _tag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _hintChip(IconData icon, Color color, String label) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontSize: 13)),
      ],
    );
  }

  Widget _actionButton(
    IconData icon,
    Color bgColor,
    Color iconColor,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: iconColor.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 30),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'theme/app_colors.dart';
export 'theme/app_colors.dart'; // 既存画面の `import '../main.dart';` で AppColors を取得できるよう再エクスポート
import 'screens/input_screen.dart';
import 'screens/liked_screen.dart';
import 'screens/fridge_screen.dart';
import 'screens/saved_plans_screen.dart';
import 'screens/saved_shopping_lists_screen.dart';
import 'services/subscription_service.dart';
import 'services/ingredient_price_service.dart';
import 'screens/profile_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/user_profile_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  // ATT許可リクエストは UI 表示後に行う（MainShell.initState 内）
  // Apple ガイドライン: ウィンドウが表示されてから requestTrackingAuthorization() を呼ぶこと
  await MobileAds.instance.initialize();
  await SubscriptionService().initialize();
  await IngredientPriceService().initializeDefaults();
  await UserProfileService().initialize();
  runApp(const KondateApp());
}

class KondateApp extends StatelessWidget {
  const KondateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meshia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
          iconTheme: IconThemeData(color: AppColors.textPrimary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // ATT許可リクエスト: UI表示後に実行（Apple ガイドライン準拠）
      // main() で呼ぶとウィンドウ未表示でシステムが無視するため、ここで実行する
      final trackingStatus = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (trackingStatus == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }

      if (!mounted) return;
      if (!UserProfileService().isOnboardingDone) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(),
            fullscreenDialog: true,
          ),
        );
      }
    });
  }

  Key _likedKey = UniqueKey();
  Key _shoppingKey = UniqueKey();
  Key _savedKey = UniqueKey();

  List<Widget> get _pages => [
    const InputScreen(),
    LikedScreen(key: _likedKey),
    SavedShoppingListsScreen(key: _shoppingKey),
    SavedPlansScreen(key: _savedKey),
    const FridgeScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.divider, width: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                _navItem(0, Icons.home_rounded, Icons.home_outlined, 'ホーム'),
                _navItem(1, Icons.favorite_rounded, Icons.favorite_border_rounded, 'いいね'),
                _navItem(2, Icons.shopping_cart_rounded, Icons.shopping_cart_outlined, '買い物'),
                _navItem(3, Icons.bookmark_rounded, Icons.bookmark_border_rounded, 'プラン'),
                _navItem(4, Icons.kitchen_rounded, Icons.kitchen_outlined, '冷蔵庫'),
                _navItem(5, Icons.person_rounded, Icons.person_outline_rounded, 'プロフィール'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData activeIcon, IconData inactiveIcon, String label) {
    final isActive = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          if (index == 1) _likedKey = UniqueKey();
          if (index == 2) _shoppingKey = UniqueKey();
          if (index == 3) _savedKey = UniqueKey();
          _currentIndex = index;
        }),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? Colors.white : AppColors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

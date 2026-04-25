import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class SubscriptionService {
  static final SubscriptionService _instance = SubscriptionService._internal();
  factory SubscriptionService() => _instance;
  SubscriptionService._internal();

  bool _isPremium = false;
  bool get isPremium => _isPremium;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  // 購入中の商品ID と Completer（_onPurchaseUpdated から解決する）
  String? _pendingProductId;
  Completer<bool?>? _purchaseCompleter;

  // 購入復元の Completer
  Completer<bool>? _restoreCompleter;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _isPremium = prefs.getBool('is_premium') ?? false;

    // 購入ストリームは1つだけ登録する
    _purchaseSubscription = InAppPurchase.instance.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: (_) {},
    );
  }

  void _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    bool anyRestored = false;

    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _setPremium(true);
        await InAppPurchase.instance.completePurchase(purchase);

        if (purchase.status == PurchaseStatus.restored) {
          anyRestored = true;
        }

        // 購入フローの完了を通知
        if (_pendingProductId == purchase.productID &&
            _purchaseCompleter != null &&
            !_purchaseCompleter!.isCompleted) {
          _purchaseCompleter!.complete(true);
          _pendingProductId = null;
        }
      } else if (purchase.status == PurchaseStatus.error ||
          purchase.status == PurchaseStatus.canceled) {
        await InAppPurchase.instance.completePurchase(purchase);

        if (_pendingProductId == purchase.productID &&
            _purchaseCompleter != null &&
            !_purchaseCompleter!.isCompleted) {
          _purchaseCompleter!.complete(false);
          _pendingProductId = null;
        }
      }
    }

    // 復元フローの完了を通知
    if (_restoreCompleter != null && !_restoreCompleter!.isCompleted) {
      _restoreCompleter!.complete(anyRestored || _isPremium);
      _restoreCompleter = null;
    }
  }

  Future<void> _setPremium(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium', value);
    _isPremium = value;
  }

  Future<ProductDetails?> _queryProduct(String productId) async {
    final available = await InAppPurchase.instance.isAvailable();
    print('[IAP] isAvailable: $available');
    if (!available) return null;
    final response =
        await InAppPurchase.instance.queryProductDetails({productId});
    print('[IAP] productId: $productId');
    print('[IAP] found: ${response.productDetails.length} products');
    print('[IAP] notFound: ${response.notFoundIDs}');
    print('[IAP] error: ${response.error}');
    if (response.productDetails.isEmpty) return null;
    return response.productDetails.first;
  }

  Future<bool?> purchaseMonthly() => _purchaseProduct(premiumMonthlyProductId);

  Future<bool?> purchaseAnnual() => _purchaseProduct(premiumAnnualProductId);

  Future<bool?> _purchaseProduct(String productId) async {
    final product = await _queryProduct(productId);
    if (product == null) return null; // 商品取得失敗（未登録 or オフライン）

    _pendingProductId = productId;
    _purchaseCompleter = Completer<bool?>();

    try {
      final param = PurchaseParam(productDetails: product);
      await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
    } catch (_) {
      _pendingProductId = null;
      _purchaseCompleter = null;
      return false;
    }

    return _purchaseCompleter!.future.timeout(
      const Duration(minutes: 5),
      onTimeout: () {
        _pendingProductId = null;
        _purchaseCompleter = null;
        return false;
      },
    );
  }

  Future<bool> restorePurchases() async {
    _restoreCompleter = Completer<bool>();

    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (_) {
      _restoreCompleter = null;
      return _isPremium;
    }

    return _restoreCompleter!.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        _restoreCompleter = null;
        return _isPremium;
      },
    );
  }

  void dispose() {
    _purchaseSubscription?.cancel();
  }
}

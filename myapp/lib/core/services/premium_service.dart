import 'package:shared_preferences/shared_preferences.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class PremiumService {
  final SharedPreferences _prefs;
  static const String _premiumKey = 'is_premium_user';

  PremiumService(this._prefs);

  bool get isPremium => _prefs.getBool(_premiumKey) ?? false;

  Future<void> setPremium(bool value) async {
    await _prefs.setBool(_premiumKey, value);
  }

  Future<bool> purchasePremium() async {
    try {
      final bool available = await InAppPurchase.instance.isAvailable();
      if (!available) return false;

      const Set<String> productIds = {'earthquake_hub_premium'};
      final ProductDetailsResponse response = 
          await InAppPurchase.instance.queryProductDetails(productIds);

      if (response.productDetails.isEmpty) return false;

      final ProductDetails productDetails = response.productDetails.first;
      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: productDetails,
      );

      await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: purchaseParam,
      );

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> restorePurchases() async {
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      // Handle error
    }
  }
}
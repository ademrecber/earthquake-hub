import 'dart:io' show Platform;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// App Store Billing Service - iOS için premium durumu App Store'dan kontrol eder
/// CRITICAL: Premium durumu App Store'dan gelir - Giriş yapmaya gerek yok
/// App Store zaten kullanıcının Apple ID'sini biliyor
/// PROJECT_PLAN.md: Professional Premium System with App Store Connect
class AppStoreBillingService {
  static AppStoreBillingService? _instance;
  static AppStoreBillingService get instance => 
      _instance ??= AppStoreBillingService._();
  
  AppStoreBillingService._();

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  final StreamController<bool> _premiumStatusController = 
      StreamController<bool>.broadcast();
  
  Stream<bool> get premiumStatusStream => _premiumStatusController.stream;
  
  // Product IDs - App Store Connect'te tanımlı olmalı
  static const Set<String> _productIds = {
    'premium_monthly',
    'premium_yearly',
  };

  bool _isPremium = false;
  bool _isAvailable = false;
  List<ProductDetails> _products = [];

  /// Service'i başlat
  Future<void> initialize() async {
    try {
      // Sadece iOS'ta çalış
      if (!Platform.isIOS) {
        if (kDebugMode) {
          print('⚠️ App Store Billing sadece iOS için');
        }
        return;
      }

      // App Store Billing mevcut mu?
      _isAvailable = await _inAppPurchase.isAvailable();
      
      if (!_isAvailable) {
        if (kDebugMode) {
          print('⚠️ App Store Billing mevcut değil');
        }
        return;
      }

      // Purchase updates dinle
      _inAppPurchase.purchaseStream.listen(
        _onPurchaseUpdate,
        onDone: () => _premiumStatusController.close(),
        onError: (error) {
          if (kDebugMode) {
            print('❌ Purchase stream error: $error');
          }
        },
      );

      // Ürünleri yükle
      await _loadProducts();
      
      // Mevcut satın alımları kontrol et
      await _restorePurchases();
      
      if (kDebugMode) {
        print('✅ App Store Billing başlatıldı');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ App Store Billing başlatma hatası: $e');
      }
    }
  }

  /// Ürünleri App Store'dan yükle
  Future<void> _loadProducts() async {
    try {
      final ProductDetailsResponse response = 
          await _inAppPurchase.queryProductDetails(_productIds);
      
      if (response.error != null) {
        if (kDebugMode) {
          print('❌ Ürün yükleme hatası: ${response.error}');
        }
        return;
      }

      _products = response.productDetails;
      
      if (kDebugMode) {
        print('✅ ${_products.length} ürün yüklendi');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Ürün yükleme hatası: $e');
      }
    }
  }

  /// Mevcut satın alımları geri yükle (Restore Purchase)
  Future<void> _restorePurchases() async {
    try {
      await _inAppPurchase.restorePurchases();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Restore purchase hatası: $e');
      }
    }
  }

  /// Purchase güncellemelerini işle
  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        // Satın alma bekleniyor
        continue;
      }

      if (purchase.status == PurchaseStatus.error) {
        // Hata
        if (kDebugMode) {
          print('❌ Purchase hatası: ${purchase.error}');
        }
        continue;
      }

      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // Premium aktif!
        _isPremium = true;
        _premiumStatusController.add(true);
        
        if (kDebugMode) {
          print('✅ Premium aktif: ${purchase.productID}');
        }

        // Purchase'ı tamamla
        if (purchase.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchase);
        }
      }

      if (purchase.status == PurchaseStatus.canceled) {
        // İptal edildi
        _isPremium = false;
        _premiumStatusController.add(false);
      }
    }
  }

  /// Premium durumu kontrol et
  bool get isPremium {
    // App Store'dan premium durumunu kontrol et
    // Giriş yapmaya gerek yok - App Store zaten kullanıcıyı tanıyor
    return _isPremium;
  }

  /// Premium satın al
  Future<bool> purchasePremium(String productId) async {
    try {
      if (!_isAvailable) {
        if (kDebugMode) {
          print('⚠️ App Store Billing mevcut değil');
        }
        return false;
      }

      final product = _products.firstWhere(
        (p) => p.id == productId,
        orElse: () => throw Exception('Ürün bulunamadı: $productId'),
      );

      final purchaseParam = PurchaseParam(
        productDetails: product,
      );

      await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
      
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Premium satın alma hatası: $e');
      }
      return false;
    }
  }

  /// Satın alımları geri yükle (Restore Purchase - "Hesabım Var")
  Future<bool> restorePurchases() async {
    try {
      if (!_isAvailable) {
        return false;
      }

      await _restorePurchases();
      
      // Premium durumunu kontrol et
      return _isPremium;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Restore purchase hatası: $e');
      }
      return false;
    }
  }

  /// Ürün listesi
  List<ProductDetails> get products => _products;

  /// App Store Billing mevcut mu?
  bool get isAvailable => _isAvailable;
}


import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// Google Play Billing Service - Premium durumu Google Play'den kontrol eder
/// CRITICAL: Premium durumu Google Play Billing'e bağlı - Giriş yapmaya gerek yok
/// Google Play zaten kullanıcının Google hesabını biliyor
/// PROJECT_PLAN.md: Professional Premium System with Google Play Billing
class GooglePlayBillingService {
  static GooglePlayBillingService? _instance;
  static GooglePlayBillingService get instance => 
      _instance ??= GooglePlayBillingService._();
  
  GooglePlayBillingService._();

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  final StreamController<bool> _premiumStatusController = 
      StreamController<bool>.broadcast();
  
  Stream<bool> get premiumStatusStream => _premiumStatusController.stream;
  
  // Product IDs - Google Play Console'da tanımlı olmalı
  static const Set<String> _productIds = {
    'premium_monthly',
    'premium_yearly',
  };

  bool _isPremium = false;
  bool _isAvailable = false;
  bool _isInitialized = false;
  List<ProductDetails> _products = [];
  final Set<String> _processedPurchaseIds = {}; // Duplicate purchase'ları önlemek için

  /// Service'i başlat
  Future<void> initialize() async {
    // Zaten initialize edildiyse tekrar etme
    if (_isInitialized) {
      return;
    }

    try {
      // Google Play Billing mevcut mu?
      _isAvailable = await _inAppPurchase.isAvailable();
      
      if (!_isAvailable) {
        if (kDebugMode) {
          print('⚠️ Google Play Billing mevcut değil');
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
      
      _isInitialized = true;
      
      if (kDebugMode) {
        print('✅ Google Play Billing başlatıldı');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Google Play Billing başlatma hatası: $e');
      }
    }
  }

  /// Ürünleri Google Play'den yükle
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
      // Restore purchases çağrısı purchase stream'i tetikler
      // Purchase'lar _onPurchaseUpdate içinde işlenecek
      await _inAppPurchase.restorePurchases();
      
      // Purchase stream'den purchase'ların gelmesi için kısa bir süre bekle
      // Bu, _onPurchaseUpdate'in çağrılması için zaman verir
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (kDebugMode) {
        print('🔄 Restore purchases tamamlandı. Premium durumu: $_isPremium');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Restore purchase hatası: $e');
      }
    }
  }

  /// Purchase güncellemelerini işle
  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    if (kDebugMode) {
      print('📦 Purchase update geldi: ${purchases.length} adet purchase');
    }
    
    for (final purchase in purchases) {
      final purchaseId = purchase.purchaseID ?? purchase.productID;
      if (kDebugMode) {
        print('🔍 Purchase işleniyor: $purchaseId, Status: ${purchase.status}');
      }

      if (purchase.status == PurchaseStatus.pending) {
        // Satın alma bekleniyor
        continue;
      }

      if (purchase.status == PurchaseStatus.error) {
        // Hata - Premium'i deaktif et
        _isPremium = false;
        _premiumStatusController.add(false);
        // GÜVENLİK: Sadece debug mode'da log göster (production'da gösterilmez)
        if (kDebugMode) {
          final errorCode = purchase.error?.code;
          final errorMessage = purchase.error?.message ?? 'Bilinmeyen hata';
          // GÜVENLİK: Sadece hata kodu ve genel mesaj - hassas bilgi yok
          print('❌ Purchase hatası: $errorCode - $errorMessage');
          
          // itemUnavailable hatası = Ürün Google Play Console'da tanımlı değil veya emülatörde test ediliyor
          if (errorCode == 'itemUnavailable' || errorMessage.contains('itemUnavailable')) {
            print('⚠️ Ürün bulunamadı. Google Play Console\'da ürün ID\'leri tanımlı olmalı veya gerçek cihazda test edin.');
          }
        }
        continue;
      }

      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // Premium aktif! - ÖNCE premium durumunu güncelle (duplicate kontrolünden önce)
        // Bu, restore edilen purchase'ların da premium'u aktif etmesini sağlar
        if (!_isPremium) {
          _isPremium = true;
          _premiumStatusController.add(true);
          if (kDebugMode) {
            print('✅ Premium aktif edildi: ${purchase.productID}');
          }
        }
        
        // Duplicate kontrolü - eğer zaten işlendiyse, sadece completePurchase yap
        if (_processedPurchaseIds.contains(purchaseId)) {
          if (kDebugMode) {
            print('⏭️ Purchase zaten işlendi, sadece tamamlanıyor: $purchaseId');
          }
        } else {
          // Purchase ID'sini işaretle (duplicate önlemek için)
          _processedPurchaseIds.add(purchaseId);
          if (kDebugMode) {
            print('✅ Premium aktif: ${purchase.productID}');
          }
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
    // Google Play Billing'den premium durumunu kontrol et
    // Giriş yapmaya gerek yok - Google Play zaten kullanıcıyı tanıyor
    return _isPremium;
  }

  /// Premium satın al
  Future<bool> purchasePremium(String productId) async {
    try {
      if (!_isAvailable) {
        if (kDebugMode) {
          print('⚠️ Google Play Billing mevcut değil');
        }
        return false;
      }

      if (_products.isEmpty) {
        if (kDebugMode) {
          print('⚠️ Ürünler yüklenmedi. Google Play Console\'da ürün ID\'leri tanımlı olmalı: $_productIds');
        }
        return false;
      }

      final product = _products.firstWhere(
        (p) => p.id == productId,
        orElse: () {
          if (kDebugMode) {
            print('❌ Ürün bulunamadı: $productId');
            print('📋 Mevcut ürünler: ${_products.map((p) => p.id).join(", ")}');
            print('💡 Google Play Console\'da ürün ID\'lerini kontrol edin: $_productIds');
          }
          throw Exception('Ürün bulunamadı: $productId. Google Play Console\'da tanımlı olmalı.');
        },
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

      // Restore purchases çağrısı purchase stream'i tetikler
      await _inAppPurchase.restorePurchases();
      
      // Purchase stream'den purchase'ların gelmesi için bekle
      // _onPurchaseUpdate içinde _isPremium güncellenecek
      await Future.delayed(const Duration(milliseconds: 1000));
      
      if (kDebugMode) {
        print('🔄 Restore purchases tamamlandı. Premium durumu: $_isPremium');
      }
      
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

  /// Google Play Billing mevcut mu?
  bool get isAvailable => _isAvailable;
}


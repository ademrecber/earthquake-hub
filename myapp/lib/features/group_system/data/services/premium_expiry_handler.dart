import 'package:flutter/foundation.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../group_system_injection.dart';
import '../../../auth/data/services/google_auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Premium Expiry Handler - Premium bitince grup verilerini yönetir
/// PROJECT_PLAN.md: Premium Features - Premium Expiry Management
class PremiumExpiryHandler {
  final GroupRepository _repository;
  static const String _expiryCheckKey = 'last_premium_expiry_check';
  static const String _gracePeriodStartKey = 'premium_grace_period_start';
  static const int gracePeriodDays = 7;

  PremiumExpiryHandler({
    GroupRepository? repository,
  }) : _repository = repository ?? groupSystemLocator<GroupRepository>();

  /// Premium durumu değiştiğinde çağrılır
  Future<void> handlePremiumStatusChange(bool isPremium) async {
    try {
      if (!isPremium) {
        // Premium bitti - grace period başlat
        await _startGracePeriod();
      } else {
        // Premium aktif - grace period'u iptal et
        await _cancelGracePeriod();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Premium expiry handler hatası: $e');
      }
    }
  }

  /// Grace period başlat
  Future<void> _startGracePeriod() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final gracePeriodStart = prefs.getString(_gracePeriodStartKey);
      
      if (gracePeriodStart == null) {
        // Grace period henüz başlamadı - başlat
        await prefs.setString(
          _gracePeriodStartKey,
          DateTime.now().toIso8601String(),
        );
        
        if (kDebugMode) {
          print('⏳ Premium grace period başladı (7 gün)');
        }
      } else {
        // Grace period zaten başlamış - kontrol et
        await _checkGracePeriodExpiry();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grace period başlatma hatası: $e');
      }
    }
  }

  /// Grace period'u iptal et (premium tekrar aktif oldu)
  Future<void> _cancelGracePeriod() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_gracePeriodStartKey);
      
      if (kDebugMode) {
        print('✅ Premium grace period iptal edildi');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grace period iptal hatası: $e');
      }
    }
  }

  /// Grace period süresi doldu mu kontrol et
  Future<void> _checkGracePeriodExpiry() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final gracePeriodStartStr = prefs.getString(_gracePeriodStartKey);
      
      if (gracePeriodStartStr == null) return;
      
      final gracePeriodStart = DateTime.parse(gracePeriodStartStr);
      final gracePeriodEnd = gracePeriodStart.add(Duration(days: gracePeriodDays));
      final now = DateTime.now();
      
      if (now.isAfter(gracePeriodEnd)) {
        // Grace period doldu - verileri temizle
        await _cleanupExpiredPremiumData();
        await prefs.remove(_gracePeriodStartKey);
        
        if (kDebugMode) {
          print('🗑️ Premium grace period doldu - veriler temizlendi');
        }
      } else {
        // Grace period devam ediyor
        final remainingDays = gracePeriodEnd.difference(now).inDays;
        if (kDebugMode) {
          print('⏳ Premium grace period devam ediyor ($remainingDays gün kaldı)');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grace period kontrol hatası: $e');
      }
    }
  }

  /// Süresi dolmuş premium verilerini temizle
  Future<void> _cleanupExpiredPremiumData() async {
    try {
      final userId = await _getCurrentUserId();
      if (userId == null) return;

      // Kullanıcının tüm gruplarını al
      final groups = await _repository.getUserGroups(userId);
      
      // Admin olduğu grupları arşivle
      for (final group in groups) {
        if (group.adminId == userId) {
          await _repository.archiveGroupForPremiumExpiry(group.id);
        }
      }
      
      if (kDebugMode) {
        print('✅ Premium veriler temizlendi: ${groups.length} grup arşivlendi');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Premium veri temizleme hatası: $e');
      }
    }
  }

  /// Düzenli kontrol (günlük)
  Future<void> performDailyCheck() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheckStr = prefs.getString(_expiryCheckKey);
      
      final now = DateTime.now();
      final shouldCheck = lastCheckStr == null ||
          now.difference(DateTime.parse(lastCheckStr)).inDays >= 1;
      
      if (shouldCheck) {
        // Premium durumunu kontrol et
        final isPremium = PremiumManager.instance.isPremium;
        
        if (!isPremium) {
          await _checkGracePeriodExpiry();
        }
        
        await prefs.setString(_expiryCheckKey, now.toIso8601String());
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Günlük premium kontrol hatası: $e');
      }
    }
  }

  /// Grace period kalan gün sayısı
  Future<int?> getRemainingGracePeriodDays() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final gracePeriodStartStr = prefs.getString(_gracePeriodStartKey);
      
      if (gracePeriodStartStr == null) return null;
      
      final gracePeriodStart = DateTime.parse(gracePeriodStartStr);
      final gracePeriodEnd = gracePeriodStart.add(Duration(days: gracePeriodDays));
      final now = DateTime.now();
      
      if (now.isAfter(gracePeriodEnd)) return 0;
      
      return gracePeriodEnd.difference(now).inDays;
    } catch (e) {
      return null;
    }
  }

  Future<String?> _getCurrentUserId() async {
    return GoogleAuthService.userId;
  }
}


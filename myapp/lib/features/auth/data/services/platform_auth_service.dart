import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import '../../domain/entities/user_entity.dart';
import 'google_auth_service.dart';
import 'apple_auth_service.dart';

/// Platform Auth Service - Platform'a göre doğru authentication yöntemini kullanır
/// CRITICAL: 
/// - Android: Google Sign-In
/// - iOS: Apple Sign-In
/// - Email/Password YOK - Sadece platform'ların kendi sistemleri
/// - Kullanıcı verisi Firebase Auth'da - kendi veritabanımızda saklanmaz
/// PROJECT_PLAN.md: Professional Cross-Platform Authentication
class PlatformAuthService {
  /// Platform'a göre sign-in yap
  /// Android: Google Sign-In
  /// iOS: Apple Sign-In
  static Future<UserEntity?> signIn() async {
    if (Platform.isAndroid) {
      return await GoogleAuthService.signInWithGoogle();
    } else if (Platform.isIOS) {
      return await AppleAuthService.signInWithApple();
    }
    
    if (kDebugMode) {
      print('⚠️ Desteklenmeyen platform');
    }
    return null;
  }

  /// Current user
  static UserEntity? get currentUser {
    // Firebase Auth'dan al - platform fark etmez
    return GoogleAuthService.currentUser;
  }

  /// Current user stream
  static Stream<UserEntity?> get userStream {
    // Firebase Auth stream - platform fark etmez
    return GoogleAuthService.userStream;
  }

  /// Sign out
  static Future<void> signOut() async {
    // Platform'a göre sign out
    if (Platform.isAndroid) {
      await GoogleAuthService.signOut();
    } else if (Platform.isIOS) {
      // Apple Sign-In için de aynı Firebase Auth signOut kullanılır
      await GoogleAuthService.signOut();
    }
  }

  /// Check if user is signed in
  static bool get isSignedIn {
    return GoogleAuthService.isSignedIn;
  }

  /// Get user ID
  static String? get userId {
    return GoogleAuthService.userId;
  }
}


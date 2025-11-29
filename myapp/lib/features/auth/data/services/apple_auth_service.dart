import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/premium/premium_manager.dart';

/// Apple Sign-In Service - iOS için
/// CRITICAL: Sadece iOS'ta çalışır, Apple'ın kendi sistemi
/// Kullanıcı verisi Firebase Auth'da - kendi veritabanımızda saklanmaz
/// PROJECT_PLAN.md: Professional Authentication System
class AppleAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Sign in with Apple (iOS only)
  /// CRITICAL: Kullanıcı verisi Firebase Auth'da kalır - kendi veritabanımızda saklanmaz
  static Future<UserEntity?> signInWithApple() async {
    try {
      // Sadece iOS'ta çalış
      if (!Platform.isIOS) {
        if (kDebugMode) {
          print('⚠️ Apple Sign-In sadece iOS için');
        }
        return null;
      }

      // Apple Sign-In flow
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // Firebase credential oluştur
      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      // Firebase'e sign in
      final UserCredential userCredential = 
          await _auth.signInWithCredential(oauthCredential);

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) return null;

      // Check if new user
      final isNewUser = userCredential.additionalUserInfo?.isNewUser ?? false;
      
      // Create user entity
      final user = UserEntity.fromFirebaseUser(
        firebaseUser,
        isPremium: PremiumManager.instance.isPremium,
      );

      // Save user data (sadece Firebase Auth'da - kendi veritabanımızda değil)
      await _saveUserData(user, isNewUser);

      return user;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Apple Sign-In hatası: $e');
      }
      return null;
    }
  }

  /// Save user data (sadece local cache - Firebase Auth'da zaten var)
  /// CRITICAL: Kullanıcı verisi kendi veritabanımızda saklanmaz
  static Future<void> _saveUserData(UserEntity user, bool isNewUser) async {
    try {
      // Sadece local cache için - Firebase Auth'da zaten var
      // Kendi veritabanımızda saklamıyoruz
    } catch (e) {
      // Save error
    }
  }
}


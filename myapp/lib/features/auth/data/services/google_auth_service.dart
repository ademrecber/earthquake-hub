import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/premium/premium_manager.dart';

/// Google Sign-In service
/// PROJECT_PLAN.md: lib/features/auth/data/services/google_auth_service.dart
class GoogleAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Current user stream
  static Stream<UserEntity?> get userStream {
    return _auth.authStateChanges().map((firebaseUser) {
      if (firebaseUser == null) return null;
      return UserEntity.fromFirebaseUser(
        firebaseUser,
        isPremium: PremiumManager.instance.isPremium,
      );
    });
  }

  /// Current user
  static UserEntity? get currentUser {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;
    
    return UserEntity.fromFirebaseUser(
      firebaseUser,
      isPremium: PremiumManager.instance.isPremium,
    );
  }

  /// Sign in with Google
  static Future<UserEntity?> signInWithGoogle() async {
    try {
      // Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = 
          await googleUser.authentication;

      // Firebase credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential userCredential = 
          await _auth.signInWithCredential(credential);

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) return null;

      // Check if new user
      final isNewUser = userCredential.additionalUserInfo?.isNewUser ?? false;
      
      // Create user entity
      final user = UserEntity.fromFirebaseUser(
        firebaseUser,
        isPremium: PremiumManager.instance.isPremium,
      );

      // Save user data
      await _saveUserData(user, isNewUser);

      return user;
    } catch (e) {
      // Sign-in error
      return null;
    }
  }

  /// Sign out
  /// CRITICAL: Çıkış yapınca premium otomatik deaktif olur
  static Future<void> signOut() async {
    try {
      // Önce premium'u deaktif et - Premium projenin can damarı
      // Kullanıcı çıkış yapınca premium aktif olamaz
      await PremiumManager.instance.disablePremium();
      
      // Sonra authentication çıkışı
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      // Sign-out error
    }
  }

  /// Delete account
  static Future<bool> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Delete user data first
      await _deleteUserData(user.uid);

      // Delete Firebase account
      await user.delete();
      
      // Sign out from Google
      await _googleSignIn.signOut();

      return true;
    } catch (e) {
      // Delete account error
      return false;
    }
  }

  /// Save user data to local storage
  static Future<void> _saveUserData(UserEntity user, bool isNewUser) async {
    try {
      // Save to SharedPreferences for offline access
      // Implementation will be added later
    } catch (e) {
      // Save error
    }
  }

  /// Delete user data from local storage
  static Future<void> _deleteUserData(String uid) async {
    try {
      // Clear all user data
      // Reset premium status
      await PremiumManager.instance.disablePremium();
      
      // Clear other user-specific data
      // Implementation will be added later
    } catch (e) {
      // Delete error
    }
  }

  /// Check if user is signed in
  static bool get isSignedIn => _auth.currentUser != null;

  /// Get user ID
  static String? get userId => _auth.currentUser?.uid;
}
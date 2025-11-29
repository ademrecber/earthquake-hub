import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import '../../data/services/platform_auth_service.dart';
import '../../domain/entities/user_entity.dart';

/// Login page with Google Sign-In
/// PROJECT_PLAN.md: lib/features/auth/presentation/pages/login_page.dart
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App logo/icon
              const Icon(
                Icons.security,
                size: 80,
                color: Colors.blue,
              ),
              const SizedBox(height: 24),
              
              // App title
              const Text(
                'Earthquake Hub',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              // Subtitle
              const Text(
                'Güvenli giriş yapın',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 48),
              
              // Benefits
              _buildBenefit('🔒 Verileriniz güvende'),
              _buildBenefit('☁️ Cihazlar arası senkronizasyon'),
              _buildBenefit('💎 Premium özellikler'),
              _buildBenefit('📱 Yedekleme ve geri yükleme'),
              
              const SizedBox(height: 48),
              
              // Platform Sign-In button (Android: Google, iOS: Apple)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _signIn,
                  icon: _isLoading 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Platform.isIOS
                          ? const Icon(Icons.apple, color: Colors.white)
                          : Image.asset(
                              'assets/images/google_logo.png',
                              height: 24,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(Icons.login, color: Colors.white);
                              },
                            ),
                  label: Text(
                    _isLoading 
                        ? 'Giriş yapılıyor...' 
                        : Platform.isIOS
                            ? 'Apple ile Giriş Yap'
                            : 'Google ile Giriş Yap',
                    style: const TextStyle(fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Platform.isIOS ? Colors.black : Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Skip button
              TextButton(
                onPressed: _skipLogin,
                child: const Text(
                  'Şimdilik Atla',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Privacy note
              const Text(
                'Giriş yaparak Gizlilik Politikası ve Kullanım Şartları\'nı kabul etmiş olursunuz.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefit(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 20),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  /// Platform'a göre sign-in yap
  /// Android: Google Sign-In
  /// iOS: Apple Sign-In
  /// CRITICAL: Email/Password YOK - Sadece platform'ların kendi sistemleri
  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    
    try {
      // Platform'a göre sign-in yap
      final UserEntity? user = await PlatformAuthService.signIn();
      
      if (user != null && mounted) {
        // Success - navigate to main app
        // Try to pop first (if opened as dialog), otherwise navigate to home
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        } else {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      } else if (mounted) {
        // Failed
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Giriş yapılamadı. Lütfen tekrar deneyin.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bir hata oluştu. Lütfen tekrar deneyin.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _skipLogin() {
    // Continue as anonymous user
    // Try to pop first (if opened as dialog), otherwise navigate to home
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }
}
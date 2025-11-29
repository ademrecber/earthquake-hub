import 'package:flutter/material.dart';
import '../../features/auth/data/services/platform_auth_service.dart';
import 'auth_gate.dart';
import 'premium_feature_gate.dart';

/// Premium Auth Gate Widget - Hem authentication hem premium kontrolü
/// CRITICAL: Premium özellikler sadece authenticated ve premium kullanıcılar için
/// PROJECT_PLAN.md: Modüler Premium + Authentication System
class PremiumAuthGate extends StatelessWidget {
  final Widget child;
  final String featureName;
  final String? description;
  final bool showOverlay;

  const PremiumAuthGate({
    super.key,
    required this.child,
    required this.featureName,
    this.description,
    this.showOverlay = true,
  });

  @override
  Widget build(BuildContext context) {
    // ÖNCE authentication kontrolü - Premium projenin can damarı
    if (!PlatformAuthService.isSignedIn) {
      return AuthGate(
        featureName: featureName,
        description: description ?? 'Bu özellik için giriş yapmanız gerekiyor',
        showAuthOverlay: showOverlay,
        child: child,
      );
    }

    // SONRA premium kontrolü
    return PremiumFeatureGate(
      featureName: featureName,
      description: description,
      showUpgradeOverlay: showOverlay,
      child: child,
    );
  }
}


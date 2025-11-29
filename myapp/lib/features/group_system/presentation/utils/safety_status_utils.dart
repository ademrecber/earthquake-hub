import 'package:flutter/material.dart';
import '../../domain/entities/family_group.dart';

/// Safety Status Utils - Güvenlik durumu yardımcı metodları
/// Modüler yapı: Utility sınıfı, bağımsız ve yeniden kullanılabilir
class SafetyStatusUtils {
  /// Güvenlik durumu için renk döndür
  static Color getSafetyStatusColor(SafetyStatus status, ColorScheme colorScheme) {
    switch (status) {
      case SafetyStatus.safe:
        return Colors.green;
      case SafetyStatus.needHelp:
        return Colors.red;
      case SafetyStatus.unknown:
        return colorScheme.onSurfaceVariant;
      case SafetyStatus.offline:
        return Colors.orange;
    }
  }

  /// Güvenlik durumu için icon döndür
  static IconData getSafetyStatusIcon(SafetyStatus status) {
    switch (status) {
      case SafetyStatus.safe:
        return Icons.check_circle;
      case SafetyStatus.needHelp:
        return Icons.warning;
      case SafetyStatus.unknown:
        return Icons.help_outline;
      case SafetyStatus.offline:
        return Icons.offline_bolt;
    }
  }

  /// Güvenlik durumu için metin döndür
  static String getSafetyStatusText(SafetyStatus status) {
    switch (status) {
      case SafetyStatus.safe:
        return 'İyi';
      case SafetyStatus.needHelp:
        return 'Yardım Lazım';
      case SafetyStatus.unknown:
        return 'Bilinmiyor';
      case SafetyStatus.offline:
        return 'Çevrimdışı';
    }
  }
}


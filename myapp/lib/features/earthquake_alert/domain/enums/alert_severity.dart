import 'package:flutter/material.dart';

enum AlertSeverity {
  low, // < 4.0 magnitude
  medium, // 4.0 - 5.4 magnitude
  high, // 5.5 - 6.9 magnitude
  critical // >= 7.0 magnitude
}

extension AlertSeverityExtension on AlertSeverity {
  static AlertSeverity fromMagnitude(double magnitude) {
    if (magnitude >= 7.0) return AlertSeverity.critical;
    if (magnitude >= 5.5) return AlertSeverity.high;
    if (magnitude >= 4.0) return AlertSeverity.medium;
    return AlertSeverity.low;
  }

  Color get color {
    switch (this) {
      case AlertSeverity.critical:
        return const Color(0xFFD32F2F); // Red
      case AlertSeverity.high:
        return const Color(0xFFFF9800); // Orange
      case AlertSeverity.medium:
        return const Color(0xFFFFC107); // Amber
      case AlertSeverity.low:
        return const Color(0xFF4CAF50); // Green
    }
  }

  String get displayName {
    switch (this) {
      case AlertSeverity.critical:
        return 'Kritik';
      case AlertSeverity.high:
        return 'Yüksek';
      case AlertSeverity.medium:
        return 'Orta';
      case AlertSeverity.low:
        return 'Düşük';
    }
  }
}


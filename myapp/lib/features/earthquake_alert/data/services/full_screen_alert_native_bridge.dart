import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/entities/earthquake_alert.dart';

class FullScreenAlertNativeBridge {
  static const MethodChannel _channel =
      MethodChannel('earthquake_alert/fullscreen');

  static Future<void> bringToForeground(EarthquakeAlert alert) async {
    if (!Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('bringToForeground', {
        'id': alert.id,
        'magnitude': alert.earthquake.magnitude,
        'location': alert.earthquake.location,
        'distanceKm': alert.distanceFromUserKm,
        'timestamp': alert.alertTime.toIso8601String(),
      });
    } catch (_) {
      // Native bridge might not be available (e.g., iOS/background isolate)
    }
  }
}



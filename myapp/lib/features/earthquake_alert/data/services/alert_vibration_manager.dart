import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';
import '../../domain/enums/alert_severity.dart';

class AlertVibrationManager {
  static final AlertVibrationManager _instance = AlertVibrationManager._internal();
  static AlertVibrationManager get instance => _instance;

  AlertVibrationManager._internal();

  /// Deprem şiddetine göre titreşim başlatır
  Future<void> triggerVibration(AlertSeverity severity) async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator != true) return;

      // HAYAT KURTARICI: TÜM DEPREMLER İÇİN MAKSIMUM TİTREŞİM!
      // Pattern: [bekle, titret, bekle, titret...] (milisaniye)
      final pattern = [0, 1000, 200, 1000, 200, 1000, 200, 1000, 200, 1000];
      
      await Vibration.vibrate(pattern: pattern);
    } catch (e) {
      if (kDebugMode) {
        print('Titreşim hatası: $e');
      }
    }
  }

  /// Titreşimi durdurur
  Future<void> stopVibration() async {
    try {
      await Vibration.cancel();
    } catch (e) {
      if (kDebugMode) {
        print('Titreşim durdurma hatası: $e');
      }
    }
  }
}

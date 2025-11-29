import 'package:flutter/foundation.dart';
import 'emergency_sound_generator.dart';
import '../../domain/enums/alert_severity.dart';

class AlertSoundManager {
  static final AlertSoundManager _instance = AlertSoundManager._internal();
  static AlertSoundManager get instance => _instance;

  AlertSoundManager._internal();

  /// Deprem şiddetine göre ses çalar
  Future<void> playAlertSound(AlertSeverity severity) async {
    try {
      // Şu an tüm şiddetler için acil durum sesi çalınıyor
      // İleride severity'ye göre farklı sesler eklenebilir
      await EmergencySoundGenerator.playEmergencyAlert();
    } catch (e) {
      if (kDebugMode) {
        print('Ses çalma hatası: $e');
      }
    }
  }

  /// Sesi durdurur
  Future<void> stopSound() async {
    try {
      await EmergencySoundGenerator.stopAllSounds();
    } catch (e) {
      if (kDebugMode) {
        print('Ses durdurma hatası: $e');
      }
    }
  }
}

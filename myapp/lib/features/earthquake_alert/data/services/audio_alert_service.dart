import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'emergency_sound_generator.dart';

class AudioAlertService {
  static final AudioPlayer _audioPlayer = AudioPlayer();
  


  static Future<void> playAlertSound() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final soundEnabled = prefs.getBool('alert_sound') ?? true;
      
      if (!soundEnabled) return;
      
      // Gerçek ses çal
      await _playActualSound();
      
    } catch (e) {
      // Ses çalma hatası
      await HapticFeedback.heavyImpact();
    }
  }

  static Future<void> _playActualSound() async {
    try {
      // HAYAT KURTARICI: Acil durum ses sistemi
      await EmergencySoundGenerator.playEmergencyAlert();
    } catch (e) {
      // Son çare - sürekli titreşim
      for (int i = 0; i < 10; i++) {
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  static Future<void> testSound(String soundType) async {
    try {
      // Test için acil durum sesi
      await EmergencySoundGenerator.testEmergencySound();
    } catch (e) {
      // Fallback - sistem sesi + titreşim
      await HapticFeedback.heavyImpact();
      await SystemSound.play(SystemSoundType.alert);
      await Future.delayed(const Duration(milliseconds: 300));
      await HapticFeedback.heavyImpact();
    }
  }

  static Future<void> stopSound() async {
    try {
      await _audioPlayer.stop();
      await EmergencySoundGenerator.stopAllSounds();
    } catch (e) {
      // Ses durdurma hatası
    }
  }

  static void dispose() {
    _audioPlayer.dispose();
  }
}
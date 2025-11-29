import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EmergencySoundGenerator {
  static final AudioPlayer _audioPlayer = AudioPlayer();

  /// Generate and play emergency alert sound
  static Future<void> playEmergencyAlert() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final soundType = prefs.getString('alert_sound_type') ?? 'system';

      // Maksimum ses seviyesi
      await _audioPlayer.setVolume(1.0);

      // Kullanıcının seçtiği ses tipine göre çal
      switch (soundType) {
        case 'system':
          await _playSystemAlerts();
          break;
        case 'vibration_only':
          await _playWithHaptics();
          return; // Ses yok, sadece titreşim
        case 'silent':
          return; // Hiçbir şey çalma
        default:
          await _playSystemAlerts();
      }

      // Haptic feedback ile güçlendir
      await _playWithHaptics();
    } catch (e) {
      // Fallback - sadece sistem sesleri
      await _playSystemAlerts();
    }
  }

  /// Play system alert sounds
  static Future<void> _playSystemAlerts() async {
    try {
      // Çoklu sistem alarm sesi
      for (int i = 0; i < 5; i++) {
        await SystemSound.play(SystemSoundType.alert);
        await Future.delayed(const Duration(milliseconds: 300));
      }
    } catch (e) {
      // Sistem sesi hatası
    }
  }

  /// Play with haptic feedback
  static Future<void> _playWithHaptics() async {
    try {
      // Güçlü titreşim paterni
      for (int i = 0; i < 8; i++) {
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 200));
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 100));
      }
    } catch (e) {
      // Haptic feedback hatası
    }
  }

  /// Test emergency sound
  static Future<void> testEmergencySound() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final soundType = prefs.getString('alert_sound_type') ?? 'system';

      switch (soundType) {
        case 'system':
          await SystemSound.play(SystemSoundType.alert);
          await Future.delayed(const Duration(milliseconds: 500));
          await SystemSound.play(SystemSoundType.alert);
          break;
        case 'vibration_only':
          // Sadece titreşim
          break;
        case 'silent':
          return; // Hiçbir şey yapma
      }

      // Titreşim (silent mod hariç)
      if (soundType != 'silent') {
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 200));
        await HapticFeedback.heavyImpact();
      }
    } catch (e) {
      // Test hatası
    }
  }

  /// Stop all sounds
  static Future<void> stopAllSounds() async {
    try {
      await _audioPlayer.stop();
    } catch (e) {
      // Stop hatası
    }
  }

  /// Get available sound types
  static List<Map<String, String>> getSoundTypes() {
    return [
      {'key': 'system', 'name': 'Sistem Alarm Sesi'},
      {'key': 'vibration_only', 'name': 'Sadece Titreşim'},
      {'key': 'silent', 'name': 'Sessiz (Sadece Bildirim)'},
    ];
  }

  /// Save sound type preference
  static Future<void> saveSoundType(String soundType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alert_sound_type', soundType);
  }

  /// Get current sound type
  static Future<String> getCurrentSoundType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('alert_sound_type') ?? 'system';
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/background_alert_service.dart';
import '../../data/services/audio_alert_service.dart';
import '../../data/services/alert_notification_service.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import '../controllers/full_screen_alert_controller.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';

class TestAlertButton extends StatefulWidget {
  const TestAlertButton({super.key});

  @override
  State<TestAlertButton> createState() => _TestAlertButtonState();
}

class _TestAlertButtonState extends State<TestAlertButton> {
  bool _isTesting = false;

  Future<void> _triggerTestAlert() async {
    if (_isTesting) return;

    setState(() => _isTesting = true);

    try {
      // Kullanıcının alert kriterlerini al
      final criteria = await BackgroundAlertService.instance.getAlertCriteria();

      // Kriterleri kontrol et

      // Kullanıcı konumunu al
      final prefs = await SharedPreferences.getInstance();
      final userLat =
          prefs.getDouble('user_latitude') ?? 41.0082; // İstanbul varsayılan
      final userLng = prefs.getDouble('user_longitude') ?? 28.9784;
      final userAddress = prefs.getString('user_address') ?? 'İstanbul';

      // Test depremi oluştur (kullanıcının GERÇEK kriterlerine uygun)
      final testMagnitude = criteria.minMagnitude + 0.1; // Kriterin hemen üstü
      final testEarthquake = EarthquakeEntity(
        id: 'test_${DateTime.now().millisecondsSinceEpoch}',
        magnitude: testMagnitude,
        latitude: userLat + 0.05, // Çok yakın konum
        longitude: userLng + 0.05,
        depth: 10.0,
        location:
            'Test Konumu ($userAddress - ${(criteria.maxDistanceKm * 0.8).toInt()}km)',
        dateTime: DateTime.now(),
        source: 'TEST_SYSTEM',
      );

      // Test alert'i oluştur
      final testAlert = EarthquakeAlert(
        id: 'test_alert_${DateTime.now().millisecondsSinceEpoch}',
        earthquake: testEarthquake,
        distanceFromUserKm: criteria.maxDistanceKm * 0.8, // Kriterin %80'i
        nearestLocationName: userAddress,
        alertTime: DateTime.now(),
        severity:
            AlertSeverityExtension.fromMagnitude(testEarthquake.magnitude),
        wasNotificationSent: false,
        wasSoundPlayed: false,
        wasVibrationTriggered: false,
        timestamp: DateTime.now(),
        message:
            '🧪 TEST: M${testMagnitude.toStringAsFixed(1)} - ${AlertSeverityExtension.fromMagnitude(testEarthquake.magnitude).displayName}',
      );

      // Alert sistemini test et
      await _executeTestAlert(testAlert, criteria);

      // Başarı mesajı
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '✅ Gerçek alert sistemi test edildi!\nKriteriniz: M${criteria.minMagnitude}+ / ${criteria.maxDistanceKm.toInt()}km\nTest: M${testEarthquake.magnitude.toStringAsFixed(1)} / ${testAlert.distanceFromUserKm.toInt()}km',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Test uyarısı hatası: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTesting = false);
      }
    }
  }

  Future<void> _executeTestAlert(
      EarthquakeAlert alert, AlertCriteria criteria) async {
    final notificationService = AlertNotificationService();

    // Bildirim gönder
    if (criteria.pushNotificationEnabled) {
      await notificationService.triggerAlert(
        alert,
        criteria,
        forceFullScreen: true,
      );
      FullScreenAlertController.instance.showAlert(alert);
    }

    // Ses çal (24/7 aktif)
    if (criteria.soundEnabled) {
      await AudioAlertService.playAlertSound();
    }

    // Test alert'ini geçmişe kaydet (TEST etiketi ile)
    final testAlertWithLabel = alert.copyWith(
      message: '🧪 TEST: ${alert.message}',
      wasNotificationSent: criteria.pushNotificationEnabled,
      wasSoundPlayed: criteria.soundEnabled,
      wasVibrationTriggered: criteria.vibrationEnabled,
    );

    // Geçmişe kaydet
    await _saveTestAlertToHistory(testAlertWithLabel);
  }

  Future<void> _saveTestAlertToHistory(EarthquakeAlert alert) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyKey = 'alert_history';
      final historyJson = prefs.getString(historyKey) ?? '[]';
      final history = List<Map<String, dynamic>>.from((historyJson.isNotEmpty)
          ? (historyJson.startsWith('[') ? json.decode(historyJson) : [])
          : []);

      history.insert(0, alert.toJson());

      // Son 100 alert'i tut
      if (history.length > 100) {
        history.removeRange(100, history.length);
      }

      await prefs.setString(historyKey, json.encode(history));
    } catch (e) {
      // Sessizce geç
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bug_report, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  '🧪 Uyarı Sistemi Testi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Alert sisteminin çalışıp çalışmadığını test edin. Gerçek deprem verisi kullanılmaz, sadece bildirim sistemi test edilir.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isTesting ? null : _triggerTestAlert,
                icon: _isTesting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(
                    _isTesting ? 'Test Ediliyor...' : 'Test Uyarısı Gönder'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '• Ayarlarınıza göre bildirim gönderilir\n• Ses ve titreşim test edilir\n• Geçmişe "TEST" etiketi ile kaydedilir',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[500],
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

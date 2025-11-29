import 'package:flutter/material.dart';
import '../../data/services/background_alert_service.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';

class LiveAlertTestWidget extends StatefulWidget {
  const LiveAlertTestWidget({super.key});

  @override
  State<LiveAlertTestWidget> createState() => _LiveAlertTestWidgetState();
}

class _LiveAlertTestWidgetState extends State<LiveAlertTestWidget> {
  bool _isMonitoring = false;
  String _testResults = '';

  @override
  void initState() {
    super.initState();
    _checkMonitoringStatus();
  }

  void _checkMonitoringStatus() {
    setState(() {
      _isMonitoring = BackgroundAlertService.instance.isMonitoring;
    });
  }

  Future<void> _startMonitoring() async {
    await BackgroundAlertService.instance.startMonitoring();
    _checkMonitoringStatus();
    setState(() {
      _testResults += '✅ Canlı monitoring başlatıldı\n';
    });
  }

  Future<void> _stopMonitoring() async {
    await BackgroundAlertService.instance.stopMonitoring();
    _checkMonitoringStatus();
    setState(() {
      _testResults += '⏹️ Monitoring durduruldu\n';
    });
  }

  Future<void> _testAlert() async {
    setState(() {
      _testResults += '🧪 Test uyarısı oluşturuluyor...\n';
    });

    // Test depremi oluştur
    final testEarthquake = EarthquakeEntity(
      id: 'test_${DateTime.now().millisecondsSinceEpoch}',
      magnitude: 4.5,
      location: 'Test Bölgesi, İstanbul',
      dateTime: DateTime.now(),
      latitude: 41.0082,
      longitude: 28.9784,
      depth: 10.0,
      source: 'TEST',
    );

    // Test uyarısı oluştur
    final testAlert = EarthquakeAlert(
      id: 'test_alert_${DateTime.now().millisecondsSinceEpoch}',
      earthquake: testEarthquake,
      distanceFromUserKm: 15.5,
      nearestLocationName: 'Test Konumu',
      alertTime: DateTime.now(),
      severity: AlertSeverity.high,
      wasNotificationSent: false,
      wasSoundPlayed: false,
      wasVibrationTriggered: false,
      timestamp: DateTime.now(),
      message: 'Test uyarısı - M4.5 deprem tespit edildi',
    );

    // Test kriterlerini al
    final criteria = await BackgroundAlertService.instance.getAlertCriteria();

    try {
      // Test uyarısını tetikle
      await BackgroundAlertService.instance
          .triggerAlert(testAlert, criteria, forceFullScreen: true);

      setState(() {
        _testResults += '🚨 Test uyarısı başarıyla gönderildi!\n';
        _testResults += '📍 Konum: ${testEarthquake.location}\n';
        _testResults += '📏 Mesafe: 15.5 km\n';
        _testResults += '⚡ Büyüklük: M${testEarthquake.magnitude}\n\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ Test uyarısı hatası: $e\n\n';
      });
    }
  }

  Future<void> _checkCriteria() async {
    final criteria = await BackgroundAlertService.instance.getAlertCriteria();
    setState(() {
      _testResults += '⚙️ Mevcut kriterler:\n';
      _testResults += '📊 Min büyüklük: ${criteria.minMagnitude}\n';
      _testResults += '📏 Max mesafe: ${criteria.maxDistanceKm} km\n';
      _testResults += '🔊 Ses: ${criteria.soundEnabled ? "Açık" : "Kapalı"}\n';
      _testResults +=
          '📳 Titreşim: ${criteria.vibrationEnabled ? "Açık" : "Kapalı"}\n\n';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isMonitoring
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _isMonitoring ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  '🧪 Canlı Bildirim Test Merkezi',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isMonitoring
                  ? 'DEPREM AĞI MODU - AFAD v2 API canlı takip (15sn polling)'
                  : 'Canlı takip kapalı - DEPREM AĞI modunu başlatın',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // Kontrol Butonları
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _isMonitoring ? _stopMonitoring : _startMonitoring,
                  icon: Icon(_isMonitoring ? Icons.stop : Icons.play_arrow),
                  label: Text(_isMonitoring ? 'Durdur' : 'Başlat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isMonitoring ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _testAlert,
                  icon: const Icon(Icons.warning),
                  label: const Text('Test Uyarısı'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _checkCriteria,
                  icon: const Icon(Icons.settings),
                  label: const Text('Kriterleri Kontrol Et'),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Test Sonuçları
            if (_testResults.isNotEmpty) ...[
              const Divider(),
              Text(
                'Test Sonuçları:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  _testResults,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _testResults = ''),
                child: const Text('Temizle'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

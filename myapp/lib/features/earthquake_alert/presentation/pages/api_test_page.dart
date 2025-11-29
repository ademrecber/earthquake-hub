import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../earthquake/data/datasources/earthquake_remote_datasource.dart';
import '../../data/services/background_alert_service.dart';
import '../../data/services/audio_alert_service.dart';
import '../widgets/live_alert_test_widget.dart';

class ApiTestPage extends StatefulWidget {
  const ApiTestPage({super.key});

  @override
  State<ApiTestPage> createState() => _ApiTestPageState();
}

class _ApiTestPageState extends State<ApiTestPage> {
  String _testResults = '';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔧 API Test Merkezi'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LiveAlertTestWidget(),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _testAfadApi,
              icon: const Icon(Icons.public),
              label: const Text('AFAD API Test'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _testAfadV2Api,
              icon: const Icon(Icons.rocket_launch),
              label: const Text('🚀 AFAD v2 API Test (Yeni)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _testUsgsApi,
              icon: const Icon(Icons.language),
              label: const Text('USGS API Test'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _testBackgroundService,
              icon: const Icon(Icons.timer),
              label: const Text('Background Service Test'),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _testSound,
              icon: const Icon(Icons.volume_up),
              label: const Text('Ses Test'),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _testResults.isEmpty ? 'Test sonuçları burada görünecek...' : _testResults,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testAfadApi() async {
    setState(() {
      _isLoading = true;
      _testResults = '🔄 AFAD API (Eski) test ediliyor...\n';
    });

    try {
      final datasource = EarthquakeRemoteDataSourceImpl(dio: Dio());
      final earthquakes = await datasource.getEarthquakes(
        minMagnitude: 3.0,
        country: 'TR',
        networks: ['AFAD'], // Sadece AFAD
        limit: 5,
      );

      setState(() {
        _testResults += '✅ AFAD API (Eski) başarılı!\n';
        _testResults += '📊 ${earthquakes.length} deprem bulundu\n';
        if (earthquakes.isNotEmpty) {
          final eq = earthquakes.first;
          _testResults += '🎯 Son deprem: M${eq.magnitude} - ${eq.location}\n';
          _testResults += '📅 Tarih: ${eq.dateTime}\n';
        }
        _testResults += '\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ AFAD API (Eski) hatası: $e\n\n';
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testAfadV2Api() async {
    setState(() {
      _isLoading = true;
      _testResults += '🚀 AFAD v2 API (Yeni) test ediliyor...\n';
    });

    try {
      final datasource = EarthquakeRemoteDataSourceImpl(dio: Dio());
      
      // Direkt AFAD v2 fonksiyonunu çağır
      final earthquakes = await datasource.fetchAfadV2Realtime(
        minMagnitude: 2.0,
        limit: 10,
      );

      setState(() {
        _testResults += '✅ AFAD v2 API başarılı!\n';
        _testResults += '📊 ${earthquakes.length} canlı deprem bulundu\n';
        _testResults += '⏰ Zaman aralığı: Son 2 saat\n';
        _testResults += '🔄 Polling: 10 saniyede bir\n';
        
        if (earthquakes.isNotEmpty) {
          final eq = earthquakes.first;
          _testResults += '🎯 En son deprem: M${eq.magnitude} - ${eq.location}\n';
          _testResults += '📅 Tarih: ${eq.dateTime}\n';
          _testResults += '📍 Konum: ${eq.latitude}, ${eq.longitude}\n';
          
          // Son 5 depremi listele
          _testResults += '\n📋 Son 5 Deprem:\n';
          for (int i = 0; i < earthquakes.take(5).length; i++) {
            final e = earthquakes[i];
            _testResults += '${i + 1}. M${e.magnitude} - ${e.location} (${e.dateTime.toString().substring(11, 19)})\n';
          }
        }
        _testResults += '\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ AFAD v2 API hatası: $e\n\n';
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testUsgsApi() async {
    setState(() {
      _isLoading = true;
      _testResults += '🔄 USGS API test ediliyor...\n';
    });

    try {
      final datasource = EarthquakeRemoteDataSourceImpl(dio: Dio());
      final earthquakes = await datasource.getEarthquakes(
        minMagnitude: 4.0,
        country: 'global',
        limit: 5,
      );

      setState(() {
        _testResults += '✅ USGS API başarılı!\n';
        _testResults += '📊 ${earthquakes.length} deprem bulundu\n';
        if (earthquakes.isNotEmpty) {
          final eq = earthquakes.first;
          _testResults += '🎯 Son deprem: M${eq.magnitude} - ${eq.location}\n';
          _testResults += '📅 Tarih: ${eq.dateTime}\n';
        }
        _testResults += '\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ USGS API hatası: $e\n\n';
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testBackgroundService() async {
    setState(() {
      _isLoading = true;
      _testResults += '🔄 Background Service test ediliyor...\n';
    });

    try {
      final service = BackgroundAlertService.instance;
      
      setState(() {
        _testResults += '📊 Monitoring durumu: ${service.isMonitoring ? "Aktif" : "Pasif"}\n';
      });

      if (!service.isMonitoring) {
        await service.startMonitoring();
        setState(() {
          _testResults += '▶️ Monitoring başlatıldı\n';
        });
      }

      // Test criteria
      final criteria = await service.getAlertCriteria();
      setState(() {
        _testResults += '⚙️ Min büyüklük: ${criteria.minMagnitude}\n';
        _testResults += '📏 Max mesafe: ${criteria.maxDistanceKm}km\n';
        _testResults += '🔊 Ses: ${criteria.soundEnabled ? "Açık" : "Kapalı"}\n';
        _testResults += '✅ Background Service çalışıyor!\n\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ Background Service hatası: $e\n\n';
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testSound() async {
    setState(() {
      _testResults += '🔊 Ses test ediliyor...\n';
    });

    try {
      await AudioAlertService.playAlertSound();
      setState(() {
        _testResults += '✅ Ses başarıyla çalındı!\n\n';
      });
    } catch (e) {
      setState(() {
        _testResults += '❌ Ses hatası: $e\n\n';
      });
    }
  }
}
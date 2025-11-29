import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/live_earthquake_monitor.dart';
import '../../domain/entities/alert_criteria.dart';
import '../../../multi_location/data/services/multi_location_service.dart';
import '../../../multi_location/data/repositories/multi_location_repository_impl.dart';

class AlertDebugPage extends StatefulWidget {
  const AlertDebugPage({super.key});

  @override
  State<AlertDebugPage> createState() => _AlertDebugPageState();
}

class _AlertDebugPageState extends State<AlertDebugPage> {
  String _debugInfo = 'Debug bilgileri yükleniyor...';
  bool _isMonitoring = false;

  @override
  void initState() {
    super.initState();
    _loadDebugInfo();
    _isMonitoring = LiveEarthquakeMonitor.instance.isMonitoring;
  }

  Future<void> _loadDebugInfo() async {
    final buffer = StringBuffer();
    
    try {
      // Alert Criteria
      final prefs = await SharedPreferences.getInstance();
      final criteriaJson = prefs.getString('alert_criteria');
      
      buffer.writeln('🔧 ALERT KRİTERLERİ:');
      if (criteriaJson != null) {
        final criteria = AlertCriteria.fromJson(json.decode(criteriaJson));
        buffer.writeln('✅ Kaydedilmiş kriterler bulundu');
        buffer.writeln('   - Aktif: ${criteria.isActive}');
        buffer.writeln('   - Min Magnitude: ${criteria.minMagnitude}');
        buffer.writeln('   - Max Distance: ${criteria.maxDistanceKm} km');
        buffer.writeln('   - Ses: ${criteria.soundEnabled}');
        buffer.writeln('   - Titreşim: ${criteria.vibrationEnabled}');
        buffer.writeln('   - Push: ${criteria.pushNotificationEnabled}');
      } else {
        buffer.writeln('❌ Kaydedilmiş kriter yok - varsayılan kullanılacak');
        final defaultCriteria = AlertCriteria.defaultCriteria;
        buffer.writeln('   - Min Magnitude: ${defaultCriteria.minMagnitude}');
        buffer.writeln('   - Max Distance: ${defaultCriteria.maxDistanceKm} km');
      }
      
      buffer.writeln('');
      
      // User Locations
      buffer.writeln('📍 KULLANICI KONUMLARI:');
      final multiLocationService = MultiLocationService(MultiLocationRepositoryImpl());
      final activeLocations = await multiLocationService.getActiveLocations();
      
      if (activeLocations.isNotEmpty) {
        buffer.writeln('✅ ${activeLocations.length} aktif konum bulundu:');
        for (final loc in activeLocations) {
          buffer.writeln('   - ${loc.name}: ${loc.latitude}, ${loc.longitude}');
        }
      } else {
        buffer.writeln('❌ Aktif konum yok - fallback kontrol ediliyor...');
        
        final lat = prefs.getDouble('user_latitude');
        final lng = prefs.getDouble('user_longitude');
        final address = prefs.getString('user_address');
        
        if (lat != null && lng != null) {
          buffer.writeln('✅ Fallback konum bulundu:');
          buffer.writeln('   - ${address ?? 'Mevcut Konum'}: $lat, $lng');
        } else {
          buffer.writeln('❌ Hiçbir konum bulunamadı!');
        }
      }
      
      buffer.writeln('');
      
      // Monitoring Status
      buffer.writeln('🚨 MONİTÖRİNG DURUMU:');
      buffer.writeln('   - Aktif: ${LiveEarthquakeMonitor.instance.isMonitoring}');
      buffer.writeln('   - Kontrol aralığı: 10 saniye');
      
      buffer.writeln('');
      
      // Alert History
      final history = await LiveEarthquakeMonitor.instance.getAlertHistory();
      buffer.writeln('📋 UYARI GEÇMİŞİ:');
      buffer.writeln('   - Toplam uyarı: ${history.length}');
      if (history.isNotEmpty) {
        buffer.writeln('   - Son uyarı: ${history.first.alertTime}');
        buffer.writeln('   - Son deprem: M${history.first.earthquake.magnitude} ${history.first.earthquake.location}');
      }
      
    } catch (e) {
      buffer.writeln('❌ Debug bilgisi yüklenirken hata: $e');
    }
    
    setState(() {
      _debugInfo = buffer.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alert Debug'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDebugInfo,
          ),
        ],
      ),
      body: Column(
        children: [
          // Control Panel
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      _isMonitoring ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: _isMonitoring ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isMonitoring ? 'DEPREM AĞI AKTİF' : 'DEPREM AĞI PASİF',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _isMonitoring ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (_isMonitoring) {
                            await LiveEarthquakeMonitor.instance.stopMonitoring();
                          } else {
                            await LiveEarthquakeMonitor.instance.startMonitoring();
                          }
                          setState(() {
                            _isMonitoring = LiveEarthquakeMonitor.instance.isMonitoring;
                          });
                        },
                        icon: Icon(_isMonitoring ? Icons.stop : Icons.play_arrow),
                        label: Text(_isMonitoring ? 'Durdur' : 'Başlat'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isMonitoring ? Colors.red : Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Manuel kontrol başlatıldı...')),
                          );
                          // Debug bilgilerini yenile
                          await _loadDebugInfo();
                        },
                        icon: const Icon(Icons.search),
                        label: const Text('Manuel Kontrol'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Debug Info
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  _debugInfo,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
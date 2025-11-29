import 'package:flutter/material.dart';
import 'dart:async';
import '../../data/services/background_alert_service.dart';
import '../../domain/entities/alert_criteria.dart';


class AlertMonitoringDebugWidget extends StatefulWidget {
  const AlertMonitoringDebugWidget({super.key});

  @override
  State<AlertMonitoringDebugWidget> createState() => _AlertMonitoringDebugWidgetState();
}

class _AlertMonitoringDebugWidgetState extends State<AlertMonitoringDebugWidget> {
  Timer? _debugTimer;
  final List<String> _debugLogs = [];
  AlertCriteria? _currentCriteria;

  bool _isMonitoring = false;
  DateTime? _lastCheck;
  int _checkCount = 0;

  @override
  void initState() {
    super.initState();
    _startDebugMonitoring();
    _loadCurrentCriteria();
  }

  @override
  void dispose() {
    _debugTimer?.cancel();
    super.dispose();
  }

  void _startDebugMonitoring() {
    _debugTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _updateDebugInfo();
    });
  }

  Future<void> _loadCurrentCriteria() async {
    final criteria = await BackgroundAlertService.instance.getAlertCriteria();
    if (mounted) {
      setState(() {
        _currentCriteria = criteria;
      });
    }
  }

  void _updateDebugInfo() {
    if (mounted) {
      setState(() {
        _isMonitoring = BackgroundAlertService.instance.isMonitoring;
        _lastCheck = DateTime.now();
        _checkCount++;
      });
    }
  }

  Future<void> _manualEarthquakeCheck() async {
    _addDebugLog('🔍 Manuel deprem kontrolü başlatıldı...');
    
    try {
      // Public earthquake check metodunu kullan
      final service = BackgroundAlertService.instance;
      await service.checkForEarthquakes();
      
      _addDebugLog('✅ Manuel kontrol tamamlandı');
    } catch (e) {
      _addDebugLog('❌ Manuel kontrol hatası: $e');
    }
  }

  void _addDebugLog(String message) {
    if (mounted) {
      setState(() {
        _debugLogs.insert(0, '${DateTime.now().toString().substring(11, 19)} - $message');
        if (_debugLogs.length > 20) {
          _debugLogs.removeRange(20, _debugLogs.length);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: ExpansionTile(
        leading: Icon(
          _isMonitoring ? Icons.monitor_heart : Icons.monitor_heart_outlined,
          color: _isMonitoring ? Colors.green : Colors.red,
        ),
        title: Text(
          '🔍 Gerçek Deprem Monitoring',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _isMonitoring ? Colors.green : Colors.red,
          ),
        ),
        subtitle: Text(
          _isMonitoring ? 'Aktif - $_checkCount kontrol' : 'Pasif',
          style: TextStyle(
            color: _isMonitoring ? Colors.green : Colors.red,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Monitoring Status
                _buildStatusSection(),
                const SizedBox(height: 16),
                
                // Current Criteria
                _buildCriteriaSection(),
                const SizedBox(height: 16),
                
                // Manual Check Button
                _buildManualCheckSection(),
                const SizedBox(height: 16),
                
                // Debug Logs
                _buildDebugLogsSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isMonitoring ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _isMonitoring ? Colors.green : Colors.red,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isMonitoring ? Icons.check_circle : Icons.error,
                color: _isMonitoring ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Monitoring Durumu',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _isMonitoring ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Durum: ${_isMonitoring ? "Aktif (15sn polling)" : "Pasif"}'),
          if (_lastCheck != null)
            Text('Son Kontrol: ${_lastCheck!.toString().substring(11, 19)}'),
          Text('Toplam Kontrol: $_checkCount'),
        ],
      ),
    );
  }

  Widget _buildCriteriaSection() {
    if (_currentCriteria == null) {
      return const Text('Kriterler yükleniyor...');
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '⚙️ Mevcut Alert Kriterleri',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Min Büyüklük: M${_currentCriteria!.minMagnitude}'),
          Text('Max Mesafe: ${_currentCriteria!.maxDistanceKm.toInt()} km'),
          Text('Push Bildirim: ${_currentCriteria!.pushNotificationEnabled ? "Açık" : "Kapalı"}'),
          Text('Ses: ${_currentCriteria!.soundEnabled ? "Açık" : "Kapalı"}'),
          Text('Aktif: ${_currentCriteria!.isActive ? "Evet" : "Hayır"}'),
        ],
      ),
    );
  }

  Widget _buildManualCheckSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🔍 Manuel Deprem Kontrolü',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Gerçek AFAD/USGS API\'lerinden canlı deprem verisi çeker ve kriterlerinize göre kontrol eder.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _manualEarthquakeCheck,
            icon: const Icon(Icons.refresh),
            label: const Text('Şimdi Gerçek Deprem Kontrol Et'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDebugLogsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '📋 Canlı Debug Logları',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _debugLogs.clear();
                });
              },
              child: const Text('Temizle'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 200,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(8),
          ),
          child: _debugLogs.isEmpty
              ? const Center(
                  child: Text(
                    'Henüz log yok...',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: _debugLogs.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Text(
                        _debugLogs[index],
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
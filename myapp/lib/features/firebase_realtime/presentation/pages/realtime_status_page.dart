import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/services/firebase_fcm_service.dart';
import '../../data/services/websocket_service.dart';
import '../../../earthquake_alert/presentation/widgets/test_alert_button.dart';
import '../../../earthquake_alert/data/services/background_alert_service.dart';

class RealtimeStatusPage extends StatefulWidget {
  const RealtimeStatusPage({super.key});

  @override
  State<RealtimeStatusPage> createState() => _RealtimeStatusPageState();
}

class _RealtimeStatusPageState extends State<RealtimeStatusPage> {
  bool _fcmStatus = false;
  bool _webSocketStatus = false;
  bool _backgroundServiceStatus = false;
  bool _isSystemRunning = false;
  String? _fcmToken;
  @override
  void initState() {
    super.initState();
    _checkStatuses();
    _setupStatusCallback();
  }

  void _setupStatusCallback() {
    BackgroundAlertService.instance.setStatusChangeCallback(() {
      if (mounted) {
        _checkStatuses();
      }
    });
  }

  Future<void> _checkStatuses() async {
    final fcmService = FirebaseFCMService.instance;
    final alertService = BackgroundAlertService.instance;
    final webSocketService = WebSocketService();

    setState(() {
      _fcmStatus = fcmService.isAvailable;
      _fcmToken = fcmService.currentToken;
      _webSocketStatus = webSocketService.isConnected; // Gerçek durum
      _backgroundServiceStatus = alertService.isMonitoring;
      _isSystemRunning = _fcmStatus && _backgroundServiceStatus;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerçek Zamanlı Sistem'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sistem Durumu',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              _buildStatusCard(
                title: 'Firebase Cloud Messaging',
                subtitle: _fcmStatus ? 'Bağlı' : 'Bağlantısız',
                isActive: _fcmStatus,
                icon: Icons.cloud_queue,
                details: _fcmToken != null
                    ? 'Token: ${_fcmToken!.substring(0, 20)}...'
                    : 'Token yok',
              ),
              const SizedBox(height: 12),
              _buildStatusCard(
                title: 'WebSocket Bağlantısı',
                subtitle: _webSocketStatus ? 'Bağlı' : 'Bağlanıyor',
                isActive: _webSocketStatus,
                icon: Icons.wifi,
                details: 'AFAD Gerçek Zamanlı Akış',
              ),
              const SizedBox(height: 12),
              _buildStatusCard(
                title: 'Arka Plan Servisi',
                subtitle: _backgroundServiceStatus ? 'Çalışıyor' : 'Durduruldu',
                isActive: _backgroundServiceStatus,
                icon: Icons.settings_backup_restore,
                details: _backgroundServiceStatus
                    ? 'Deprem izleme aktif - Kullanıcı ayarlarına göre'
                    : 'Deprem izleme durduruldu',
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isSystemRunning
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isSystemRunning ? Colors.green : Colors.red,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _isSystemRunning
                          ? Icons.play_circle_filled
                          : Icons.pause_circle_filled,
                      size: 48,
                      color: _isSystemRunning ? Colors.green : Colors.red,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isSystemRunning ? 'SİSTEM AKTİF' : 'SİSTEM DURDURULDU',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _isSystemRunning ? Colors.green : Colors.red,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSystemRunning
                            ? _stopRealtimeSystem
                            : _startRealtimeSystem,
                        icon: Icon(
                            _isSystemRunning ? Icons.stop : Icons.play_arrow),
                        label: Text(_isSystemRunning
                            ? 'İzlemeyi Durdur'
                            : 'İzlemeyi Başlat'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isSystemRunning ? Colors.red : Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const TestAlertButton(),
              const SizedBox(height: 16), // Alt boşluk ekle
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required String title,
    required String subtitle,
    required bool isActive,
    required IconData icon,
    required String details,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isActive ? Colors.green : Colors.red,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle),
            Text(
              details,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Icon(
          isActive ? Icons.check_circle : Icons.error,
          color: isActive ? Colors.green : Colors.red,
        ),
      ),
    );
  }

  Future<void> _startRealtimeSystem() async {
    try {
      // Mevcut BackgroundAlertService'i kullan (bağımsız olma!)
      await BackgroundAlertService.instance.startMonitoring();
      await FirebaseFCMService.instance.initialize();
      await WebSocketService().connect();
      // Enhanced background service crash yapıyor, kaldırıyorum
      // await EnhancedBackgroundService().startService();

      await _checkStatuses();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Gerçek zamanlı deprem izleme başlatıldı'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _stopRealtimeSystem() async {
    try {
      // Mevcut BackgroundAlertService'i kullan (bağımsız olma!)
      BackgroundAlertService.instance.stopMonitoring();
      // Enhanced background service crash yapıyor, kaldırıyorum
      // await EnhancedBackgroundService().stopService();
      WebSocketService().disconnect();

      await _checkStatuses();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⏹️ Gerçek zamanlı deprem izleme durduruldu'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

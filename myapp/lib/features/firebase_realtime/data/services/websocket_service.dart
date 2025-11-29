import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  factory WebSocketService() => _instance;
  WebSocketService._internal();

  WebSocketChannel? _channel;
  StreamSubscription? _connectionSubscription;

  bool _isConnected = false;

  final StreamController<Map<String, dynamic>> _earthquakeController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get earthquakeStream =>
      _earthquakeController.stream;

  Future<void> connect() async {
    if (_isConnected) return;

    try {
      // Simulated connection (AFAD gerçek WebSocket yok)
      await Future.delayed(const Duration(milliseconds: 500)); // Daha hızlı

      // Network kontrolü
      final hasNetwork = await checkNetworkConnection();
      if (!hasNetwork) {
        throw Exception('Network bağlantısı yok');
      }

      _isConnected = true;
      // Heartbeat'i kaldır (performans için)

      // WebSocket connected to AFAD
    } catch (e) {
      // WebSocket connection failed
      _isConnected = false;
    }
  }

  // Heartbeat kaldırıldı (performans optimizasyonu)

  Future<bool> checkNetworkConnection() async {
    final connectivityResults = await Connectivity().checkConnectivity();
    return !connectivityResults.contains(ConnectivityResult.none);
  }

  void disconnect() {
    _isConnected = false;
    _connectionSubscription?.cancel();
    _channel?.sink.close();
    _channel = null;
  }

  bool get isConnected => _isConnected;

  void dispose() {
    disconnect();
    _earthquakeController.close();
  }
}

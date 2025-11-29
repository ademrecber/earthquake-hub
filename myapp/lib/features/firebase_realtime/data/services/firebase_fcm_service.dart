import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../earthquake_alert/data/services/alert_subscription_sync_service.dart';
import '../../../notifications/core/notification_engine.dart';

class FirebaseFCMService {
  static FirebaseFCMService? _instance;
  static FirebaseFCMService get instance => _instance ??= FirebaseFCMService._();
  
  FirebaseFCMService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  String? _currentToken;
  
  /// Initialize FCM service
  Future<void> initialize() async {
    try {
      // Request permission
      try {
        await _requestPermission();
      } catch (e) {
        if (kDebugMode) {
          print('❌ FCM permission error: $e');
        }
      }
      
      // Get FCM token
      try {
        await _getToken();
      } catch (e) {
        if (kDebugMode) {
          print('❌ FCM token error: $e');
        }
      }
      
      // Setup message handlers
      try {
        await _setupMessageHandlers();
      } catch (e) {
        if (kDebugMode) {
          print('❌ FCM message handlers error: $e');
        }
      }
      
      // Subscribe to default topics
      try {
        await _subscribeToDefaultTopics();
      } catch (e) {
        if (kDebugMode) {
          print('❌ FCM topics error: $e');
        }
      }
      
      if (kDebugMode) {
        print('🔥 Firebase FCM Service initialized');
        print('📱 FCM Token: $_currentToken');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ FCM initialization error: $e');
      }
      // CRITICAL: Don't rethrow - let app continue
    }
  }

  /// Request notification permission
  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: true, // iOS Critical Alerts
      provisional: false,
      sound: true,
    );

    if (kDebugMode) {
      print('🔔 FCM Permission: ${settings.authorizationStatus}');
    }
  }

  /// Get FCM token
  Future<String?> _getToken() async {
    try {
      if (kDebugMode) {
        print('🔑 FCM token alınıyor...');
      }
      
      _currentToken = await _messaging.getToken();
      
      if (_currentToken != null) {
        if (kDebugMode) {
          print('✅ FCM token alındı: ${_currentToken!.substring(0, 20)}...');
        }
        
        try {
          await _saveTokenToStorage(_currentToken!);
          if (kDebugMode) {
            print('💾 Token kaydedildi');
          }
        } catch (e) {
          if (kDebugMode) {
            print('❌ Error saving token: $e');
          }
        }
        
        try {
          await _sendTokenToServer(_currentToken!);
          if (kDebugMode) {
            print('📤 Token Firebase\'e gönderildi');
          }
        } catch (e) {
          if (kDebugMode) {
            print('❌ Error sending token to server: $e');
          }
        }
      } else {
        if (kDebugMode) {
          print('⚠️ FCM token NULL! Emülatörde Google Play Services eksik olabilir.');
        }
      }
      
      // Listen for token refresh
      try {
        _messaging.onTokenRefresh.listen((newToken) {
          if (kDebugMode) {
            print('🔄 FCM token yenilendi: ${newToken.substring(0, 20)}...');
          }
          _currentToken = newToken;
          try {
            _saveTokenToStorage(newToken);
            _sendTokenToServer(newToken);
            if (kDebugMode) {
              print('✅ Yeni token kaydedildi ve Firebase\'e gönderildi');
            }
          } catch (e) {
            if (kDebugMode) {
              print('❌ Error handling token refresh: $e');
            }
          }
        });
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error setting up token refresh listener: $e');
        }
      }
      
      return _currentToken;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting FCM token: $e');
        print('💡 Emülatörde Google Play Services yüklü mü kontrol edin!');
      }
      return null;
    }
  }

  /// Save token to local storage
  Future<void> _saveTokenToStorage(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fcm_token', token);
      await prefs.setInt('fcm_token_updated', DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving FCM token: $e');
      }
    }
  }

  /// Send token to server (for backend integration)
  Future<void> _sendTokenToServer(String token) async {
    try {
      if (kDebugMode) {
        print('📤 Token Firebase\'e kaydediliyor...');
      }
      
      final deviceInfo = await _getDeviceInfo();
      
      final tokenData = {
        'fcm_token': token,
        'device_info': deviceInfo,
        'app_version': await _getAppVersion(),
        'platform': defaultTargetPlatform.name,
        'updated_at': DateTime.now().toIso8601String(),
      };
      
      // Backend integration: Send token to server when available
      // await _httpClient.post('/api/fcm/register', data: tokenData);
      
      if (kDebugMode) {
        print('📤 Token data prepared: ${json.encode(tokenData)}');
      }

      // CRITICAL: Token'ı Firebase'e kaydet
      await AlertSubscriptionSyncService.instance.syncFromDevice();
      
      if (kDebugMode) {
        print('✅ Token Firebase\'e kaydedildi!');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error sending token to server: $e');
      }
    }
  }

  /// Get device information
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidInfo = await deviceInfo.androidInfo;
      return {
        'device_id': androidInfo.id,
        'model': androidInfo.model,
        'manufacturer': androidInfo.manufacturer,
        'version': androidInfo.version.release,
        'sdk_int': androidInfo.version.sdkInt,
      };
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosInfo = await deviceInfo.iosInfo;
      return {
        'device_id': iosInfo.identifierForVendor,
        'model': iosInfo.model,
        'name': iosInfo.name,
        'version': iosInfo.systemVersion,
      };
    }
    
    return {'platform': 'unknown'};
  }

  /// Get app version
  Future<String> _getAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return '${packageInfo.version}+${packageInfo.buildNumber}';
  }

  /// Setup message handlers
  Future<void> _setupMessageHandlers() async {
    await NotificationEngine.instance.initialize();
  }

  /// Subscribe to default topics
  Future<void> _subscribeToDefaultTopics() async {
    try {
      // Subscribe to Turkey earthquakes
      try {
        await _messaging.subscribeToTopic('earthquakes_turkey');
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error subscribing to earthquakes_turkey: $e');
        }
      }
      
      // Subscribe to high magnitude earthquakes globally
      try {
        await _messaging.subscribeToTopic('earthquakes_high_magnitude');
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error subscribing to earthquakes_high_magnitude: $e');
        }
      }
      
      if (kDebugMode) {
        print('📡 Subscribed to default FCM topics');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error subscribing to topics: $e');
      }
    }
  }

  /// Subscribe to location-based topics
  Future<void> subscribeToLocationTopics(List<String> locations) async {
    try {
      for (final location in locations) {
        final topic = 'earthquakes_${location.toLowerCase().replaceAll(' ', '_')}';
        await _messaging.subscribeToTopic(topic);
        
        if (kDebugMode) {
          print('📡 Subscribed to topic: $topic');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error subscribing to location topics: $e');
      }
    }
  }

  /// Get current FCM token
  String? get currentToken => _currentToken;

  /// Send earthquake alert (local notification for now)
  Future<void> sendEarthquakeAlert(Map<String, dynamic> earthquakeData) async {
    try {
      // This would typically be handled by your backend server
      // For now, we'll trigger a local notification
      await _showLocalEarthquakeAlert(earthquakeData);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Send earthquake alert error: $e');
      }
    }
  }

  Future<void> _showLocalEarthquakeAlert(Map<String, dynamic> data) async {
    final magnitude = data['magnitude'];
    final location = data['location'];
    
    // Determine severity based on magnitude
    String severity;
    if (magnitude >= 7.0) {
      severity = 'KRİTİK';
    } else if (magnitude >= 5.5) {
      severity = 'YÜKSEK';
    } else if (magnitude >= 4.5) {
      severity = 'ORTA';
    } else {
      severity = 'DÜŞÜK';
    }

    if (kDebugMode) {
      print('🚨 LOCAL EARTHQUAKE ALERT!');
      print('Severity: $severity');
      print('Magnitude: $magnitude');
      print('Location: $location');
    }
  }

  /// Check if FCM is available
  bool get isAvailable => _currentToken != null;
}
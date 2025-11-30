import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/supabase_service.dart';

/// FCM Debug Widget
/// 
/// Shows FCM token status and helps debug notification issues
class FCMDebugWidget extends StatefulWidget {
  const FCMDebugWidget({super.key});

  @override
  State<FCMDebugWidget> createState() => _FCMDebugWidgetState();
}

class _FCMDebugWidgetState extends State<FCMDebugWidget> {
  String? _fcmToken;
  String? _savedToken;
  bool _isRegistered = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkFCMStatus();
  }

  Future<void> _checkFCMStatus() async {
    setState(() => _isLoading = true);

    try {
      // Get current FCM token
      final currentToken = await FirebaseMessaging.instance.getToken();
      setState(() => _fcmToken = currentToken);

      // Get saved token
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('fcm_token');
      setState(() => _savedToken = savedToken);

      // Check if token is registered in Supabase
      if (currentToken != null) {
        try {
          final response = await SupabaseService.instance.client
              .from('users')
              .select()
              .eq('fcm_token', currentToken)
              .maybeSingle();
          setState(() => _isRegistered = response != null);
        } catch (e) {
          setState(() => _isRegistered = false);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('FCM Debug: Error checking status: $e');
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _forceSync() async {
    setState(() => _isLoading = true);
    try {
      // Force token refresh
      await FirebaseMessaging.instance.deleteToken();
      final newToken = await FirebaseMessaging.instance.getToken();
      
      if (newToken != null) {
        // Sync to Firestore
        final prefs = await SharedPreferences.getInstance();
        final lat = prefs.getDouble('user_latitude');
        final lng = prefs.getDouble('user_longitude');
        final address = prefs.getString('user_address') ?? 'Mevcut Konum';

        if (lat != null && lng != null) {
          // Supabase'e kaydet
          final point = 'POINT($lng $lat)';
          await SupabaseService.instance.client
              .from('users')
              .upsert({
                'fcm_token': newToken,
                'location': point,
                'min_magnitude': 3.0,
                'max_distance_km': 100.0,
                'is_active': true,
                'locations': [
                  {'name': address, 'lat': lat, 'lng': lng}
                ],
                'criteria': {
                  'isActive': true,
                  'minMagnitude': 3.0,
                  'maxDistanceKm': 100.0,
                },
                'updated_at': DateTime.now().toIso8601String(),
              }, onConflict: 'fcm_token');

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('FCM token yenilendi ve Supabase\'e kaydedildi'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      }

      await _checkFCMStatus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        margin: EdgeInsets.all(16),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bug_report, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  '🔧 FCM Debug',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // FCM Token Status
            _buildStatusRow(
              'FCM Token',
              _fcmToken != null ? '✅ Var' : '❌ Yok',
              _fcmToken ?? 'Token alınamadı',
            ),
            
            const SizedBox(height: 8),
            
            // Saved Token Status
            _buildStatusRow(
              'Kayıtlı Token',
              _savedToken != null ? '✅ Var' : '❌ Yok',
              _savedToken ?? 'Kayıtlı token yok',
            ),
            
            const SizedBox(height: 8),
            
            // Supabase Registration Status
            _buildStatusRow(
              'Supabase\'de Kayıtlı',
              _isRegistered ? '✅ Evet' : '❌ Hayır',
              _isRegistered 
                ? 'Token Supabase\'de kayıtlı' 
                : 'Token Supabase\'de kayıtlı DEĞİL!',
            ),
            
            const SizedBox(height: 16),
            
            // Token Preview
            if (_fcmToken != null) ...[
              Text(
                'Token (ilk 50 karakter):',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _fcmToken!.substring(0, _fcmToken!.length > 50 ? 50 : _fcmToken!.length),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Actions
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _checkFCMStatus,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Yenile'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _forceSync,
                    icon: const Icon(Icons.sync),
                    label: const Text('Force Sync'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            
            if (!_isRegistered && _fcmToken != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Token Supabase\'de kayıtlı değil! "Force Sync" butonuna tıklayın.',
                        style: TextStyle(
                          color: Colors.red[900],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, String status, String detail) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Text(
          status,
          style: TextStyle(
            color: status.contains('✅') ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}


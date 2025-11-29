import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MapStateManager {
  static Future<LatLng?> getUserLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble('user_latitude');
      final lng = prefs.getDouble('user_longitude');
      
      if (lat != null && lng != null) {
        return LatLng(lat, lng);
      }
    } catch (e) {
      // Konum alınamadı
    }
    return null;
  }

  static void showFaultLinesMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.timeline, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text('🔴 Kuzey Anadolu  🟠 Doğu Anadolu  🟣 Ege Fay Hatları'),
            ),
          ],
        ),
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
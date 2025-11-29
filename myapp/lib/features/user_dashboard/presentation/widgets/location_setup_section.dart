import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../user_location/presentation/widgets/enhanced_location_setup_widget.dart';

class LocationSetupSection extends StatelessWidget {
  final VoidCallback onLocationSet;

  const LocationSetupSection({
    super.key,
    required this.onLocationSet,
  });

  @override
  Widget build(BuildContext context) {
    return EnhancedLocationSetupWidget(
      onLocationSet: (lat, lng, address) async {
        final messenger = ScaffoldMessenger.of(context);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('user_latitude', lat);
        await prefs.setDouble('user_longitude', lng);
        await prefs.setString('user_address', address);
        await prefs.setInt('location_updated_at', DateTime.now().millisecondsSinceEpoch);
        
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text('Konum kaydedildi: $address')),
          );
        }
        onLocationSet();
      },
    );
  }
}
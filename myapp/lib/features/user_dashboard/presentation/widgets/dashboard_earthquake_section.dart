import 'package:flutter/material.dart';
import '../../../enhanced_distance/presentation/widgets/nearby_earthquakes_widget.dart';
import '../../../enhanced_distance/domain/entities/nearby_earthquake_entity.dart';

/// Dashboard deprem bölümü
class DashboardEarthquakeSection extends StatelessWidget {
  final List<NearbyEarthquakeEntity> nearbyEarthquakes;
  final double? userLatitude;
  final double? userLongitude;
  final bool isLoading;

  const DashboardEarthquakeSection({
    super.key,
    required this.nearbyEarthquakes,
    required this.userLatitude,
    required this.userLongitude,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (nearbyEarthquakes.isNotEmpty) {
      return Column(
        children: [
          NearbyEarthquakesWidget(
            earthquakes: nearbyEarthquakes,
            userLatitude: userLatitude,
            userLongitude: userLongitude,
          ),
          const SizedBox(height: 24),
        ],
      );
    }

    if (isLoading) {
      return const Card(
        margin: EdgeInsets.all(16),
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Yakındaki depremler yükleniyor...'),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}


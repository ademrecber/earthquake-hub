import 'package:flutter/material.dart';
import '../../domain/entities/nearby_earthquake_entity.dart';

class NearbyEarthquakesWidget extends StatelessWidget {
  final List<NearbyEarthquakeEntity> earthquakes;
  final double? userLatitude;
  final double? userLongitude;

  const NearbyEarthquakesWidget({
    super.key,
    required this.earthquakes,
    this.userLatitude,
    this.userLongitude,
  });

  @override
  Widget build(BuildContext context) {
    if (earthquakes.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.location_off, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              Text(
                'Yakında deprem bulunamadı',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.near_me, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                '📍 Yakındaki Depremler (${earthquakes.length})',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),

        // En yakın 3 deprem - özel kartlar
        if (earthquakes.length >= 3) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '🎯 En Yakın 3 Deprem',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              itemBuilder: (context, index) {
                final earthquake = earthquakes[index];
                return Container(
                  width: 200,
                  margin: const EdgeInsets.only(right: 12),
                  child:
                      _buildTopEarthquakeCard(context, earthquake, index + 1),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Tüm depremler listesi (max 5)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '📋 Son ${earthquakes.length} Deprem',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: earthquakes.length, // Max 5 items
          itemBuilder: (context, index) {
            final earthquake = earthquakes[index];
            return _buildEarthquakeListItem(context, earthquake, index);
          },
        ),
      ],
    );
  }

  Widget _buildTopEarthquakeCard(
      BuildContext context, NearbyEarthquakeEntity earthquake, int rank) {
    final rankColors = [Colors.red, Colors.orange, Colors.amber];
    final rankIcons = ['🥇', '🥈', '🥉'];

    return Card(
      elevation: 4,
      color: rankColors[rank - 1].withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(rankIcons[rank - 1], style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    earthquake.distanceText,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: rankColors[rank - 1],
                          fontSize: 12,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '📊 ${earthquake.magnitude}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 3),
            Flexible(
              child: Text(
                earthquake.location,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              earthquake.timeAgo,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                    fontSize: 10,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEarthquakeListItem(
      BuildContext context, NearbyEarthquakeEntity earthquake, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getRiskColor(earthquake.riskLevel),
          child: Text(
            '${index + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text('📊 ${earthquake.magnitude}'),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _getRiskColor(earthquake.riskLevel),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                earthquake.distanceText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (earthquake.isRecent) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'YENİ',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(earthquake.location),
            const SizedBox(height: 2),
            Text(
              earthquake.timeAgo,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: Icon(
          Icons.location_on,
          color: _getRiskColor(earthquake.riskLevel),
        ),
      ),
    );
  }

  Color _getRiskColor(String riskLevel) {
    switch (riskLevel) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

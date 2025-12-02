import 'package:flutter/material.dart';
import '../../../safe_areas/domain/entities/safe_area_entity.dart';

class SafeAreasWidget extends StatelessWidget {
  final List<SafeAreaEntity> safeAreas;

  const SafeAreasWidget({
    super.key,
    required this.safeAreas,
  });

  @override
  Widget build(BuildContext context) {
    if (safeAreas.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.location_off, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              Text(
                'Güvenli alan bulunamadı',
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
              const Icon(Icons.shield, color: Colors.green),
              const SizedBox(width: 8),
              Text(
                '🛡️ Yakındaki Güvenli Alanlar',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
        
        // En yakın 3 güvenli alan - horizontal scroll
        if (safeAreas.length >= 3) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '🎯 En Yakın Güvenli Alanlar',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 3,
              itemBuilder: (context, index) {
                final area = safeAreas[index];
                return Container(
                  width: 220,
                  margin: const EdgeInsets.only(right: 12),
                  child: _buildTopSafeAreaCard(context, area, index + 1),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Tüm güvenli alanlar listesi
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '📋 Tüm Güvenli Alanlar',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: safeAreas.length,
          itemBuilder: (context, index) {
            final area = safeAreas[index];
            return _buildSafeAreaListItem(context, area, index);
          },
        ),
      ],
    );
  }

  Widget _buildTopSafeAreaCard(BuildContext context, SafeAreaEntity area, int rank) {
    final rankColors = [Colors.green, Colors.blue, Colors.orange];
    final rankIcons = ['🥇', '🥈', '🥉'];
    
    return Card(
      elevation: 4,
      color: rankColors[rank - 1].withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(rankIcons[rank - 1], style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 4),
                Text(area.typeIcon, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    area.distanceText,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: rankColors[rank - 1],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              area.name,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              area.address,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Row(
              children: [
                Icon(Icons.people, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${area.capacity} kişi',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                if (area.isOpen24h)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '24/7',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafeAreaListItem(BuildContext context, SafeAreaEntity area, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text(
            area.typeIcon,
            style: const TextStyle(fontSize: 18),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                area.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                area.distanceText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(area.address),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${area.capacity} kişi kapasitesi',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                if (area.isOpen24h) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '24 Saat Açık',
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
          ],
        ),
        trailing: const Icon(
          Icons.directions,
          color: Colors.blue,
        ),
        onTap: () {
          // Haritada göster veya yol tarifi
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${area.name} için yol tarifi açılıyor...'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }
}
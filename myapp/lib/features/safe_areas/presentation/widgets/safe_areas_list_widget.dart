import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/safe_area_entity.dart';
import '../bloc/safe_area_bloc.dart';
import '../../safe_areas_injection.dart';

/// Safe Areas List Widget
/// 
/// Displays nearby safe areas using the SafeAreaBloc
/// Automatically updates when location changes (modular integration)
class SafeAreasListWidget extends StatefulWidget {
  final double latitude;
  final double longitude;
  final double radiusKm;

  const SafeAreasListWidget({
    super.key,
    required this.latitude,
    required this.longitude,
    this.radiusKm = 5.0,
  });

  @override
  State<SafeAreasListWidget> createState() => _SafeAreasListWidgetState();
}

class _SafeAreasListWidgetState extends State<SafeAreasListWidget> {
  late SafeAreaBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = safeAreasLocator<SafeAreaBloc>()
      ..add(LoadNearbySafeAreas(
        latitude: widget.latitude,
        longitude: widget.longitude,
        radiusKm: widget.radiusKm,
      ));
  }

  @override
  void didUpdateWidget(SafeAreasListWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // MODULAR: Location changed - reload safe areas automatically
    // This enables dynamic updates when user switches locations
    if (oldWidget.latitude != widget.latitude || 
        oldWidget.longitude != widget.longitude) {
      // Reload safe areas for new location
      _bloc.add(LoadNearbySafeAreas(
        latitude: widget.latitude,
        longitude: widget.longitude,
        radiusKm: widget.radiusKm,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocBuilder<SafeAreaBloc, SafeAreaState>(
        builder: (context, state) {
          if (state is SafeAreaLoading) {
            return const Card(
              margin: EdgeInsets.all(16),
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Yakındaki güvenli alanlar yükleniyor...'),
                    ],
                  ),
                ),
              ),
            );
          }

          if (state is SafeAreaError) {
            return Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      'Güvenli alanlar yüklenirken hata oluştu',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.message,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<SafeAreaBloc>().add(
                              RefreshSafeAreas(
                                latitude: widget.latitude,
                                longitude: widget.longitude,
                                radiusKm: widget.radiusKm,
                              ),
                            );
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Yeniden Dene'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is SafeAreaLoaded) {
            final safeAreas = state.safeAreas;

            if (safeAreas.isEmpty) {
              return Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.location_off, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(
                        'Yakınlarda güvenli alan bulunamadı',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Daha geniş bir alanda arama yapmayı deneyin',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return _buildSafeAreasList(context, safeAreas);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildSafeAreasList(BuildContext context, List<SafeAreaEntity> safeAreas) {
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
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  context.read<SafeAreaBloc>().add(
                        RefreshSafeAreas(
                          latitude: widget.latitude,
                          longitude: widget.longitude,
                          radiusKm: widget.radiusKm,
                        ),
                      );
                },
                tooltip: 'Yenile',
              ),
            ],
          ),
        ),

        // Top 3 safe areas - horizontal scroll (if we have at least 3)
        if (safeAreas.length >= 3) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '🎯 En Yakın 3 Güvenli Alan',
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

        // All 5 safe areas list (limited to 5)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '📋 En Yakın ${safeAreas.length} Güvenli Alan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: safeAreas.length, // Max 5 items
          itemBuilder: (context, index) {
            final area = safeAreas[index];
            return _buildSafeAreaListItem(context, area, index);
          },
        ),
      ],
    );
  }

  Widget _buildTopSafeAreaCard(
    BuildContext context,
    SafeAreaEntity area,
    int rank,
  ) {
    final rankColors = [Colors.green, Colors.blue, Colors.orange];
    final rankIcons = ['🥇', '🥈', '🥉'];

    return Card(
      elevation: 4,
      color: rankColors[rank - 1].withValues(alpha: 0.1),
      child: InkWell(
        onTap: () => _openInMaps(context, area),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(rankIcons[rank - 1], style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Text(area.typeIcon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    area.distanceText,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: rankColors[rank - 1],
                          fontSize: 12,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              area.name,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              area.address,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (area.capacity != null) ...[
                  Icon(Icons.people, size: 12, color: Colors.grey[600]),
                  const SizedBox(width: 3),
                  Text(
                    '${area.capacity} kişi',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                  ),
                ],
                const Spacer(),
                if (area.isOpen24h)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '24/7',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildSafeAreaListItem(
    BuildContext context,
    SafeAreaEntity area,
    int index,
  ) {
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
                if (area.capacity != null) ...[
                  Icon(Icons.people, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${area.capacity} kişi kapasitesi',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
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
        onTap: () => _openInMaps(context, area),
      ),
    );
  }

  /// Open location in maps app
  static Future<void> _openInMaps(BuildContext context, SafeAreaEntity area) async {
    try {
      // Try Google Maps first (works on both Android and iOS)
      final googleMapsUrl = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${area.latitude},${area.longitude}',
      );

      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        // Fallback: Try generic maps URL
        final mapsUrl = Uri.parse(
          'geo:${area.latitude},${area.longitude}?q=${Uri.encodeComponent(area.name)}',
        );
        if (await canLaunchUrl(mapsUrl)) {
          await launchUrl(mapsUrl, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      // If maps can't be opened, show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Harita açılamadı: ${area.name}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}


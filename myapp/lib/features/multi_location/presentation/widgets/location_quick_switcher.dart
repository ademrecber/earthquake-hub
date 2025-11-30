import 'package:flutter/material.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../domain/entities/saved_location.dart';
import '../../data/services/multi_location_service.dart';
import '../../data/repositories/multi_location_repository_impl.dart';

class LocationQuickSwitcher extends StatefulWidget {
  final VoidCallback? onLocationChanged;

  const LocationQuickSwitcher({
    super.key,
    this.onLocationChanged,
  });

  @override
  State<LocationQuickSwitcher> createState() => _LocationQuickSwitcherState();
}

class _LocationQuickSwitcherState extends State<LocationQuickSwitcher> {
  late final MultiLocationService _service;
  List<SavedLocation> _locations = [];
  SavedLocation? _activeLocation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _service = MultiLocationService(MultiLocationRepositoryImpl());
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    try {
      final locations = await _service.getAllLocations();
      final activeLocation = await _service.getActiveLocation();
      if (mounted) {
        setState(() {
          _locations = locations;
          _activeLocation = activeLocation;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading || _locations.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeLocations = _locations.where((l) => l.isActive).toList();

    if (activeLocations.isEmpty) {
      return const SizedBox.shrink();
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
                Icon(
                  Icons.location_on,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.translate('my_locations', 'tr'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: activeLocations.map((location) {
                final isPrimary = _activeLocation?.id == location.id;

                return FilterChip(
                  selected: isPrimary,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getTypeIcon(location.type),
                        size: 16,
                        color: isPrimary
                            ? theme.colorScheme.onPrimary
                            : _getTypeColor(location.type),
                      ),
                      const SizedBox(width: 4),
                      Text(location.name),
                      if (isPrimary) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.star,
                          size: 12,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ],
                    ],
                  ),
                  onSelected: (selected) async {
                    if (selected && !isPrimary) {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        // Aktif konumu değiştir
                        await _service.setActiveLocation(location.id);
                        
                        // Konumları yeniden yükle (state güncellemesi için)
                        await _loadLocations();
                        
                        // Callback'i çağır (dashboard'ın state'ini güncellemesi için)
                        widget.onLocationChanged?.call();
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Ana konum ayarlanamadı: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    }
                  },
                );
              }).toList(),
            ),
            if (_activeLocation != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.my_location,
                      size: 14,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${_activeLocation!.latitude.toStringAsFixed(4)}, ${_activeLocation!.longitude.toStringAsFixed(4)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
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

  IconData _getTypeIcon(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Icons.home;
      case LocationType.work:
        return Icons.work;
      case LocationType.family:
        return Icons.family_restroom;
      case LocationType.custom:
        return Icons.place;
    }
  }

  Color _getTypeColor(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Colors.blue;
      case LocationType.work:
        return Colors.orange;
      case LocationType.family:
        return Colors.green;
      case LocationType.custom:
        return Colors.purple;
    }
  }
}

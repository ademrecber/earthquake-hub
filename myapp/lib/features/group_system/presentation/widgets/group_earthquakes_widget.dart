import 'package:flutter/material.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/entities/group_earthquake_entity.dart';
import '../../data/services/group_earthquake_filter_service.dart';
import '../../../earthquake/domain/repositories/earthquake_repository.dart';
import '../../../../core/services/service_locator.dart';

/// Group Earthquakes Widget - Grup depremleri modülü
/// Modüler yapı: Bağımsız, kendi state'ini yöneten widget
class GroupEarthquakesWidget extends StatefulWidget {
  final FamilyGroup group;

  const GroupEarthquakesWidget({
    super.key,
    required this.group,
  });

  @override
  State<GroupEarthquakesWidget> createState() => _GroupEarthquakesWidgetState();
}

class _GroupEarthquakesWidgetState extends State<GroupEarthquakesWidget> {
  List<GroupEarthquake> _groupEarthquakes = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadEarthquakes();
  }

  Future<void> _loadEarthquakes() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repository = sl<EarthquakeRepository>();
      
      final earthquakes = await GroupEarthquakeFilterService.filterGroupEarthquakes(
        group: widget.group,
        repository: repository,
      );

      if (mounted) {
        setState(() {
          _groupEarthquakes = earthquakes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Depremler yüklenirken hata oluştu';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: colorScheme.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: colorScheme.error),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadEarthquakes,
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      );
    }

    if (_groupEarthquakes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning_amber,
                size: 64, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              'Yakındaki deprem bulunamadı',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Grup kriterleri: M${widget.group.settings.minMagnitude.toStringAsFixed(1)}+, ${widget.group.settings.maxDistanceKm.toStringAsFixed(0)}km',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _loadEarthquakes,
              icon: const Icon(Icons.refresh),
              label: const Text('Yenile'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEarthquakes,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _groupEarthquakes.length,
        itemBuilder: (context, index) {
          final groupEarthquake = _groupEarthquakes[index];
          return _buildEarthquakeCard(
            context,
            groupEarthquake,
            theme,
            colorScheme,
          );
        },
      ),
    );
  }

  Widget _buildEarthquakeCard(
    BuildContext context,
    GroupEarthquake groupEarthquake,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final earthquake = groupEarthquake.earthquake;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Magnitude indicator
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _getMagnitudeColor(earthquake.magnitude, colorScheme)
                        .withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _getMagnitudeColor(earthquake.magnitude, colorScheme),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      earthquake.magnitude.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _getMagnitudeColor(earthquake.magnitude, colorScheme),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        earthquake.location,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateTime(earthquake.dateTime),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Affected members info
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.people,
                    size: 20,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${groupEarthquake.affectedMembersNames} konumuna yakın',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${groupEarthquake.closestDistance.toStringAsFixed(1)} km',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getMagnitudeColor(double magnitude, ColorScheme colorScheme) {
    if (magnitude >= 5.0) return Colors.red;
    if (magnitude >= 4.0) return Colors.orange;
    if (magnitude >= 3.0) return Colors.yellow.shade700;
    return colorScheme.primary;
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Az önce';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else {
      return '${difference.inDays} gün önce';
    }
  }
}


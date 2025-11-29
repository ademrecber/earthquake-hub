import 'package:flutter/material.dart';
import '../../domain/entities/family_group.dart';

/// Group Criteria Widget - Grup deprem kriterleri gösterimi
/// Modüler yapı: Bağımsız, yeniden kullanılabilir widget
class GroupCriteriaWidget extends StatelessWidget {
  final GroupSettings settings;
  final bool isTablet;

  const GroupCriteriaWidget({
    super.key,
    required this.settings,
    this.isTablet = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isTablet ? 12 : 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildCriteriaItem(
            icon: Icons.warning_amber,
            label: 'Min. Büyüklük',
            value: 'M${settings.minMagnitude.toStringAsFixed(1)}',
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildCriteriaItem(
            icon: Icons.location_on,
            label: 'Max. Mesafe',
            value: '${settings.maxDistanceKm.toStringAsFixed(0)} km',
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildCriteriaItem(
            icon: settings.earthquakeAlertsEnabled
                ? Icons.notifications_active
                : Icons.notifications_off,
            label: 'Bildirimler',
            value: settings.earthquakeAlertsEnabled ? 'Açık' : 'Kapalı',
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildCriteriaItem(
            icon: settings.locationSharingEnabled
                ? Icons.location_on
                : Icons.location_off,
            label: 'Konum Paylaşımı',
            value: settings.locationSharingEnabled ? 'Açık' : 'Kapalı',
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
        ],
      ),
    );
  }

  Widget _buildCriteriaItem({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme colorScheme,
    required bool isTablet,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: isTablet ? 18 : 14,
            color: colorScheme.onPrimary.withValues(alpha: 0.9),
          ),
          SizedBox(height: isTablet ? 4 : 2),
          Text(
            value,
            style: TextStyle(
              fontSize: isTablet ? 13 : 11,
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: isTablet ? 9 : 7,
              color: colorScheme.onPrimary.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}


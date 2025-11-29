import 'package:flutter/material.dart';
import '../../domain/entities/family_group.dart';

/// Group Member Status Summary - Üye durumları özeti widget'ı
/// Modüler yapı: Bağımsız, yeniden kullanılabilir widget
class GroupMemberStatusSummary extends StatelessWidget {
  final FamilyGroup group;
  final bool isTablet;

  const GroupMemberStatusSummary({
    super.key,
    required this.group,
    this.isTablet = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final safeCount = group.members
        .where((m) => m.safetyStatus == SafetyStatus.safe)
        .length;
    final needHelpCount = group.members
        .where((m) => m.safetyStatus == SafetyStatus.needHelp)
        .length;
    final unknownCount = group.members
        .where((m) => m.safetyStatus == SafetyStatus.unknown)
        .length;
    final offlineCount = group.members
        .where((m) => m.safetyStatus == SafetyStatus.offline)
        .length;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isTablet ? 12 : 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatusItem(
            icon: Icons.check_circle,
            label: 'Güvende',
            value: safeCount.toString(),
            color: Colors.green,
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildStatusItem(
            icon: Icons.warning,
            label: 'Yardım',
            value: needHelpCount.toString(),
            color: Colors.red,
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildStatusItem(
            icon: Icons.help_outline,
            label: 'Bilinmiyor',
            value: unknownCount.toString(),
            color: colorScheme.onSurfaceVariant,
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
          SizedBox(width: isTablet ? 8 : 4),
          _buildStatusItem(
            icon: Icons.offline_bolt,
            label: 'Çevrimdışı',
            value: offlineCount.toString(),
            color: Colors.orange,
            colorScheme: colorScheme,
            isTablet: isTablet,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme colorScheme,
    required bool isTablet,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 8 : 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: color.withValues(alpha: 0.5),
                width: isTablet ? 2 : 1.5,
              ),
            ),
            child: Icon(
              icon,
              size: isTablet ? 20 : 14,
              color: color,
            ),
          ),
          SizedBox(height: isTablet ? 6 : 3),
          Text(
            value,
            style: TextStyle(
              fontSize: isTablet ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: isTablet ? 10 : 8,
              color: colorScheme.onPrimary.withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}


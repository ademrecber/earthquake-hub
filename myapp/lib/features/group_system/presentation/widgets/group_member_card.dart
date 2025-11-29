import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../dialogs/select_location_dialog.dart';
import '../../../multi_location/domain/entities/saved_location.dart';
import '../utils/safety_status_utils.dart';

/// Group Member Card - Üye kartı widget'ı
/// Modüler yapı: Bağımsız, yeniden kullanılabilir widget
class GroupMemberCard extends StatelessWidget {
  final GroupMember member;
  final SavedLocation? location;
  final bool isCurrentUser;
  final String groupId;
  final VoidCallback? onLocationUpdated;

  const GroupMemberCard({
    super.key,
    required this.member,
    this.location,
    required this.isCurrentUser,
    required this.groupId,
    this.onLocationUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = SafetyStatusUtils.getSafetyStatusColor(
      member.safetyStatus,
      colorScheme,
    );
    final statusIcon = SafetyStatusUtils.getSafetyStatusIcon(
      member.safetyStatus,
    );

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
                // Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: statusColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    statusIcon,
                    color: statusColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                // Name and Status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            member.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (isCurrentUser) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Sen',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          SafetyStatusUtils.getSafetyStatusText(member.safetyStatus),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Location button (small icon button)
                if (isCurrentUser)
                  IconButton(
                    icon: Icon(
                      location != null
                          ? Icons.edit_location_alt
                          : Icons.add_location_alt,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    onPressed: () => _addLocationToMember(context),
                    tooltip:
                        location != null ? 'Konumu değiştir' : 'Konum ekle',
                  ),
              ],
            ),
            // Location info (compact)
            if (location != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location!.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _addLocationToMember(BuildContext context) async {
    final bloc = context.read<GroupBloc>();
    final messenger = ScaffoldMessenger.of(context);

    final selectedLocationId = await SelectLocationDialog.show(
      context,
      selectedLocationId: member.groupLocationId,
    );

    if (selectedLocationId != null) {
      bloc.add(SetGroupLocation(
        groupId: groupId,
        memberId: member.id,
        locationId: selectedLocationId,
      ));

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            member.groupLocationId != null
                ? 'Konum güncellendi'
                : 'Konum eklendi',
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Callback ile parent widget'a bildir
      onLocationUpdated?.call();
    }
  }
}


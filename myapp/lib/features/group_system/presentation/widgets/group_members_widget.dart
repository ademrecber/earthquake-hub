import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../../../auth/data/services/google_auth_service.dart';
import '../../../multi_location/domain/entities/saved_location.dart';
import 'group_member_card.dart';

/// Group Members Widget - Grup üyeleri modülü
/// Modüler yapı: Bağımsız, kendi state'ini yöneten widget
class GroupMembersWidget extends StatefulWidget {
  final FamilyGroup group;
  final Map<String, SavedLocation> memberLocations;

  const GroupMembersWidget({
    super.key,
    required this.group,
    required this.memberLocations,
  });

  @override
  State<GroupMembersWidget> createState() => _GroupMembersWidgetState();
}

class _GroupMembersWidgetState extends State<GroupMembersWidget> {
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final userId = GoogleAuthService.userId;
    setState(() => _currentUserId = userId);
  }

  void _onLocationUpdated() {
    // Grup detaylarını yeniden yükle
    context.read<GroupBloc>().add(LoadGroupDetails(widget.group.id));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (widget.group.members.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline,
                size: 64, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              'Henüz üye yok',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: widget.group.members.length,
      itemBuilder: (context, index) {
        final member = widget.group.members[index];
        final location = widget.memberLocations[member.id];
        final isCurrentUser = member.id == _currentUserId;

        return GroupMemberCard(
          member: member,
          location: location,
          isCurrentUser: isCurrentUser,
          groupId: widget.group.id,
          onLocationUpdated: _onLocationUpdated,
        );
      },
    );
  }
}


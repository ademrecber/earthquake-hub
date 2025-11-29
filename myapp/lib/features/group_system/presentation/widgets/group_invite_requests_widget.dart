import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/group_invite_request.dart';
import '../bloc/group_bloc.dart';

/// Group Invite Requests Widget - Bekleyen davetler modülü
/// Modüler yapı: Bağımsız, kendi state'ini yöneten widget
class GroupInviteRequestsWidget extends StatefulWidget {
  final String groupId;
  final String adminId;
  final List<GroupInviteRequest> pendingInvites;

  const GroupInviteRequestsWidget({
    super.key,
    required this.groupId,
    required this.adminId,
    required this.pendingInvites,
  });

  @override
  State<GroupInviteRequestsWidget> createState() =>
      _GroupInviteRequestsWidgetState();
}

class _GroupInviteRequestsWidgetState extends State<GroupInviteRequestsWidget> {
  bool _hasLoaded = false; // Sadece bir kez yükle

  @override
  void initState() {
    super.initState();
    // Bekleyen davetleri sadece bir kez yükle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasLoaded) {
        _hasLoaded = true;
        context.read<GroupBloc>().add(
              LoadPendingInvites(
                groupId: widget.groupId,
                adminId: widget.adminId,
              ),
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocBuilder<GroupBloc, GroupState>(
      buildWhen: (previous, current) {
        // Sadece GroupDetailsLoaded state'inde rebuild et
        // Diğer state'lerde rebuild etme (sürekli yükleniyor hatasını önle)
        return current is GroupDetailsLoaded;
      },
      builder: (context, state) {
        // State'ten güncel pendingInvites'i al
        List<GroupInviteRequest> invites = widget.pendingInvites;
        if (state is GroupDetailsLoaded) {
          invites = state.pendingInvites;
        }

        if (invites.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'Bekleyen davet yok',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'QR kod okuyanlar burada görünecek',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            context.read<GroupBloc>().add(
                  LoadPendingInvites(
                    groupId: widget.groupId,
                    adminId: widget.adminId,
                  ),
                );
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: invites.length,
            itemBuilder: (context, index) {
              final invite = invites[index];
              return _buildInviteCard(context, invite, theme, colorScheme);
            },
          ),
        );
      },
    );
  }

  Widget _buildInviteCard(
    BuildContext context,
    GroupInviteRequest invite,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kullanıcı bilgisi
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.person,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invite.userName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatDateTime(invite.requestedAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Beklemede',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // İzinler
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verdiği İzinler:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (invite.permissions.shareLocation)
                        _buildPermissionChip(
                            'Konum', Icons.location_on, colorScheme),
                      if (invite.permissions.shareProfile)
                        _buildPermissionChip(
                            'Profil', Icons.person, colorScheme),
                      if (invite.permissions.earthquakeAlerts)
                        _buildPermissionChip(
                            'Deprem Uyarıları', Icons.warning, colorScheme),
                      if (invite.permissions.emergencyContact)
                        _buildPermissionChip(
                            'Acil İletişim', Icons.phone, colorScheme),
                      if (invite.permissions.safetyStatus)
                        _buildPermissionChip(
                            'Güvenlik Durumu', Icons.shield, colorScheme),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Aksiyon butonları
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectInvite(context, invite),
                    icon: const Icon(Icons.close),
                    label: const Text('Reddet'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _approveInvite(context, invite),
                    icon: const Icon(Icons.check),
                    label: const Text('Kabul Et'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionChip(
      String label, IconData icon, ColorScheme colorScheme) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.5),
      labelStyle: TextStyle(
        fontSize: 12,
        color: colorScheme.onPrimaryContainer,
      ),
    );
  }

  void _approveInvite(BuildContext context, GroupInviteRequest invite) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Daveti Onayla'),
        content: Text(
            '${invite.userName} gruba eklenmek istiyor. Onaylıyor musunuz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
                   context.read<GroupBloc>().add(
                           ApproveInvite(
                             requestId: invite.id,
                             adminId: widget.adminId,
                             groupId: widget.groupId,
                           ),
                         );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${invite.userName} gruba eklendi'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Onayla'),
          ),
        ],
      ),
    );
  }

  void _rejectInvite(BuildContext context, GroupInviteRequest invite) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Daveti Reddet'),
        content: Text(
            '${invite.userName} davetini reddetmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
                     context.read<GroupBloc>().add(
                           RejectInvite(
                             requestId: invite.id,
                             adminId: widget.adminId,
                             groupId: widget.groupId,
                           ),
                         );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${invite.userName} daveti reddedildi'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Reddet'),
          ),
        ],
      ),
    );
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

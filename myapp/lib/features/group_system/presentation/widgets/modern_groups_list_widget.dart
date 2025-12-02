import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../pages/modern_group_detail_page.dart';
import '../pages/modern_create_group_page.dart';
import '../../../auth/data/services/platform_auth_service.dart';

/// Modern Groups List Widget - Premium sayfasında kullanılacak modern grup listesi
/// PROJECT_PLAN.md: Premium Features - Grup Sistemi
class ModernGroupsListWidget extends StatefulWidget {
  const ModernGroupsListWidget({super.key});

  @override
  State<ModernGroupsListWidget> createState() => _ModernGroupsListWidgetState();
}

class _ModernGroupsListWidgetState extends State<ModernGroupsListWidget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadGroups();
    });
  }

  void _loadGroups() {
    try {
      if (!mounted) return;

      final userId = PlatformAuthService.userId;
      final bloc = context.read<GroupBloc>();

      // Eğer userId null veya boşsa, boş liste göster
      // Premium aktifse sayfa açılır, ama grupları görmek için giriş gerekli
      if (userId == null || userId.isEmpty) {
        // Direkt boş liste state'ine geç
        bloc.add(LoadUserGroups(''));
        return;
      }

      bloc.add(LoadUserGroups(userId));
    } catch (e) {
      if (mounted) {
        // Hata durumunda kullanıcıya bilgi ver
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Grup yükleme hatası: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Tekrar Dene',
              onPressed: _loadGroups,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Premium aktifse giriş kontrolü yapma - direkt grup listesini göster
    // Eğer kullanıcı giriş yapmamışsa, Firestore sorgusu boş liste döner
    // Grup oluştururken giriş kontrolü yapılabilir
    return BlocBuilder<GroupBloc, GroupState>(
      builder: (context, state) {
        // Initial state - loading göster
        if (state is GroupInitial || state is GroupLoading) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  'Gruplar yükleniyor...',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        if (state is GroupError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline,
                      size: 48, color: Colors.red.shade300),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadGroups,
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is GroupsLoaded) {
          if (state.groups.isEmpty) {
            return _buildEmptyState(context, theme);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'Aile Gruplarım',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _createNewGroup(context),
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      label: const Text('Yeni Grup'),
                    ),
                  ],
                ),
              ),

              // Groups List
              Flexible(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shrinkWrap: true,
                  itemCount: state.groups.length,
                  itemBuilder: (context, index) {
                    final group = state.groups[index];
                    return _buildGroupCard(context, group, theme);
                  },
                ),
              ),
            ],
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildGroupCard(
      BuildContext context, FamilyGroup group, ThemeData theme) {
    final isAdmin = group.adminId == PlatformAuthService.userId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          // Context'i önce al
          final bloc = context.read<GroupBloc>();
          final navigator = Navigator.of(context);

          navigator
              .push(
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: bloc,
                child: ModernGroupDetailPage(groupId: group.id),
              ),
            ),
          )
              .then((_) {
            // Geri dönünce grupları yeniden yükle
            if (mounted) {
              _loadGroups();
            }
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Group Icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue.shade400,
                      Colors.blue.shade600,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.group,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              // Group Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            group.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Admin',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.orange.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      group.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.people,
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '${group.memberCount} üye',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.warning,
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          'M${group.settings.minMagnitude.toStringAsFixed(1)}+',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Arrow
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.group_add,
                  size: 64,
                  color: Colors.blue.shade300,
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Henüz Grup Yok',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aile ve arkadaşlarınızla güvenlik takibi için grup oluşturun',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _createNewGroup(context),
              icon: const Icon(Icons.add_circle),
              label: const Text('İlk Grubu Oluştur'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  void _createNewGroup(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<GroupBloc>(),
          child: const ModernCreateGroupPage(),
        ),
      ),
    ).then((created) {
      if (created == true) {
        _loadGroups();
      }
    });
  }
}

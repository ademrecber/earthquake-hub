import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../widgets/modern_qr_display_widget.dart';
import '../widgets/group_criteria_widget.dart';
import '../widgets/group_earthquakes_widget.dart';
import '../widgets/group_members_widget.dart';
import '../widgets/group_member_status_summary.dart';
import '../widgets/group_invite_requests_widget.dart';
import '../widgets/group_settings_widget.dart';
import '../utils/group_admin_helper.dart';
import '../../../multi_location/domain/entities/saved_location.dart';
import '../../../auth/data/services/platform_auth_service.dart';

/// Modern Group Detail Page - Modern ve çekici grup detay sayfası
/// PROJECT_PLAN.md: Premium Features - Grup Detay Sayfası
class ModernGroupDetailPage extends StatefulWidget {
  final String groupId;

  const ModernGroupDetailPage({
    super.key,
    required this.groupId,
  });

  @override
  State<ModernGroupDetailPage> createState() => _ModernGroupDetailPageState();
}

class _ModernGroupDetailPageState extends State<ModernGroupDetailPage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    context.read<GroupBloc>().add(LoadGroupDetails(widget.groupId));
  }

  void _initializeTabController(FamilyGroup group) {
    if (_tabController != null) {
      _tabController!.dispose();
    }
    // Merkezi admin helper kullan - Premium kontrolü dahil
    final tabCount = GroupAdminHelper.getAdminTabCount(group);
    _tabController = TabController(
      length: tabCount,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      floatingActionButton: BlocBuilder<GroupBloc, GroupState>(
        builder: (context, state) {
          if (state is GroupDetailsLoaded) {
            return FloatingActionButton.extended(
              onPressed: () => _showStatusUpdateSheet(context, state.group),
              icon: const Icon(Icons.health_and_safety),
              label: const Text('Durumumu Güncelle'),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            );
          }
          return const SizedBox.shrink();
        },
      ),
      body: BlocBuilder<GroupBloc, GroupState>(
        builder: (context, state) {
          if (state is GroupLoading) {
            return Center(
              child: CircularProgressIndicator(color: colorScheme.primary),
            );
          }

          if (state is GroupError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context
                        .read<GroupBloc>()
                        .add(LoadGroupDetails(widget.groupId)),
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            );
          }

          if (state is GroupDetailsLoaded) {
            // TabController'ı sadece bir kez initialize et
            // Sürekli yeniden oluşturmayı engelle
            final tabCount = GroupAdminHelper.getAdminTabCount(state.group);
            if (_tabController == null) {
              // İlk kez oluştur
              _initializeTabController(state.group);
            } else if (_tabController!.length != tabCount) {
              // Tab sayısı değişmişse yeniden oluştur
              _initializeTabController(state.group);
            }

            return _buildContent(context, state, theme, colorScheme);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    GroupDetailsLoaded state,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final group = state.group;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;

    // Responsive değerler
    final expandedHeight = isTablet ? 220.0 : 160.0;
    final topPadding = isTablet ? 70.0 : 50.0;
    final horizontalPadding = isTablet ? 24.0 : 16.0;
    final verticalSpacing = isTablet ? 12.0 : 8.0;

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          // App Bar
          SliverAppBar(
            expandedHeight: expandedHeight,
            pinned: true,
            elevation: 0,
            backgroundColor: colorScheme.surface,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                group.name,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: isTablet ? 20 : 16,
                ),
              ),
              centerTitle: true,
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primaryContainer,
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      topPadding,
                      horizontalPadding,
                      verticalSpacing,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Üye durumları özeti (Modüler widget)
                          GroupMemberStatusSummary(
                            group: group,
                            isTablet: isTablet,
                          ),
                          SizedBox(height: verticalSpacing),
                          // Grup kriterleri ve ayarlar (Modüler widget)
                          GroupCriteriaWidget(
                            settings: group.settings,
                            isTablet: isTablet,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              // Merkezi admin kontrolü - Sadece admin görebilir
              if (GroupAdminHelper.isAdmin(group)) ...[
                IconButton(
                  icon: Icon(Icons.qr_code, color: colorScheme.onSurface),
                  onPressed: () => _showQRCode(context, state),
                ),
                IconButton(
                  icon: Icon(Icons.settings, color: colorScheme.onSurface),
                  onPressed: () => _showGroupSettings(context, group),
                ),
              ],
            ],
          ),

          // Tabs (sadece controller hazırsa)
          if (_tabController != null)
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  controller: _tabController!,
                  labelColor: colorScheme.primary,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  indicatorColor: colorScheme.primary,
                  tabs: _buildAdminTabs(group),
                ),
                colorScheme.surface,
              ),
            ),
        ];
      },
      body: _tabController == null
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController!,
              children: _buildTabViews(state),
            ),
    );
  }

  /// Modüler tab yapısı - Gelecekte başka tab'lar eklenebilir
  /// Merkezi admin kontrolü kullanılıyor
  List<Widget> _buildAdminTabs(FamilyGroup group) {
    final tabs = <Widget>[
      const Tab(text: 'Üyeler', icon: Icon(Icons.people)),
      const Tab(text: 'Depremler', icon: Icon(Icons.warning)),
    ];

    // Davetler tab'ı - Sadece admin görebilir
    if (GroupAdminHelper.canAccessInvitesTab(group)) {
      tabs.add(const Tab(text: 'Davetler', icon: Icon(Icons.person_add)));
    }

    return tabs;
  }

  /// Modüler tab view yapısı - Gelecekte başka widget'lar eklenebilir
  /// ÖNEMLİ: Widget sayısı TabController length'i ile eşleşmeli!
  List<Widget> _buildTabViews(GroupDetailsLoaded state) {
    final group = state.group;
    final canAccessInvites = GroupAdminHelper.canAccessInvitesTab(group);

    // TabController length'i ile eşleşmeli
    // Admin ise: 3 widget (Üyeler, Depremler, Davetler)
    // Admin değilse: 2 widget (Üyeler, Depremler)
    if (canAccessInvites) {
      return [
        // Modüler yapı: Üyeler widget'ı ayrı modül
        GroupMembersWidget(
          group: group,
          memberLocations: Map<String, SavedLocation>.fromEntries(
            state.memberLocations.entries.where((e) => e.value != null).map(
                  (e) => MapEntry(e.key, e.value!),
                ),
          ),
        ),
        // Modüler yapı: Depremler widget'ı ayrı modül
        GroupEarthquakesWidget(group: group),
        // Modüler yapı: Davetler widget'ı (sadece admin görebilir)
        GroupInviteRequestsWidget(
          groupId: group.id,
          adminId: group.adminId,
          pendingInvites: state.pendingInvites,
        ),
      ];
    } else {
      return [
        // Modüler yapı: Üyeler widget'ı ayrı modül
        GroupMembersWidget(
          group: group,
          memberLocations: Map<String, SavedLocation>.fromEntries(
            state.memberLocations.entries.where((e) => e.value != null).map(
                  (e) => MapEntry(e.key, e.value!),
                ),
          ),
        ),
        // Modüler yapı: Depremler widget'ı ayrı modül
        GroupEarthquakesWidget(group: group),
      ];
    }
  }

  void _showQRCode(BuildContext context, GroupDetailsLoaded state) {
    if (state.qrCode == null) {
      context.read<GroupBloc>().add(
            GenerateQRCode(
              groupId: state.group.id,
              adminId: state.group.adminId,
            ),
          );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ModernQRDisplayWidget(
          qrCode: state.qrCode!,
          groupName: state.group.name,
        ),
      ),
    );
  }

  void _showGroupSettings(BuildContext context, FamilyGroup group) {
    // Merkezi admin kontrolü - Sadece admin ayarları görebilir
    if (!GroupAdminHelper.canAccessAdminFeatures(group)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu özelliğe erişim yetkiniz yok'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // GroupBloc'u modal dışında al (modal builder'ı içinde değil)
    final groupBloc = context.read<GroupBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BlocProvider.value(
        value: groupBloc,
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (sheetContext, scrollController) => Container(
            decoration: BoxDecoration(
              color: Theme.of(sheetContext).colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(sheetContext)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Title
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.settings,
                        color: Theme.of(sheetContext).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Grup Ayarları',
                        style: Theme.of(sheetContext)
                            .textTheme
                            .titleLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                // Settings content
                Expanded(
                  child: GroupSettingsWidget(group: group),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showStatusUpdateSheet(BuildContext context, FamilyGroup group) {
    // Parent context'ten GroupBloc'u al
    final groupBloc = context.read<GroupBloc>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => Container(
        decoration: BoxDecoration(
          color: Theme.of(modalContext).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Durumunu Güncelle',
              style: Theme.of(modalContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),
            _buildStatusOption(
              modalContext,
              groupBloc,
              group,
              SafetyStatus.safe,
              'Güvendeyim',
              Icons.check_circle,
              Colors.green,
            ),
            const SizedBox(height: 12),
            _buildStatusOption(
              modalContext,
              groupBloc,
              group,
              SafetyStatus.needHelp,
              'Yardım Lazım',
              Icons.warning,
              Colors.red,
            ),
            const SizedBox(height: 12),
            _buildStatusOption(
              modalContext,
              groupBloc,
              group,
              SafetyStatus.unknown,
              'Durumum Belirsiz',
              Icons.help,
              Colors.grey,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOption(
    BuildContext context,
    GroupBloc bloc,
    FamilyGroup group,
    SafetyStatus status,
    String label,
    IconData icon,
    Color color,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          final userId = PlatformAuthService.userId;
          if (userId == null) return;

          final member = group.members.firstWhere(
            (m) => m.id == userId,
            orElse: () => GroupMember(
              id: userId,
              name: 'Ben',
              isActive: true,
              role: MemberRole.member,
              safetyStatus: SafetyStatus.unknown,
            ),
          );

          bloc.add(
            ReportSafetyStatus(
              groupId: group.id,
              memberId: userId,
              memberName: member.name,
              status: status,
            ),
          );
          Navigator.pop(context);
        },
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;

  _SliverAppBarDelegate(this.tabBar, this.backgroundColor);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: backgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

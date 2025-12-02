import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../bloc/sos_state.dart';
import '../../../../shared/widgets/premium_feature_gate.dart';
import '../../domain/entities/sos_call_entity.dart';

/// Tab 2: Geçmiş SOS'lar (Premium kontrolü ile)
class SosHistoryTab extends StatefulWidget {
  final TabController? tabController;

  const SosHistoryTab({
    super.key,
    required this.tabController,
  });

  @override
  State<SosHistoryTab> createState() => _SosHistoryTabState();
}

class _SosHistoryTabState extends State<SosHistoryTab> {
  bool _hasLoadedInitial = false;
  int? _lastTabIndex;

  @override
  void initState() {
    super.initState();
    _lastTabIndex = widget.tabController?.index;
    widget.tabController?.addListener(_onTabChanged);
    // İlk yükleme - sadece bir kez
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.tabController != null &&
          widget.tabController!.index == 1) {
        _loadInitialData();
      }
    });
  }

  @override
  void reassemble() {
    super.reassemble();
    // Hot reload sırasında state'i resetle
    _hasLoadedInitial = false;
    if (widget.tabController?.index == 1) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    widget.tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    final currentIndex = widget.tabController?.index;
    // Tab 1'e geçildiğinde ve daha önce yüklenmemişse yükle
    if (currentIndex == 1 && _lastTabIndex != 1) {
      _lastTabIndex = 1;
      _hasLoadedInitial = false;
      _loadInitialData();
    }
  }

  void _loadInitialData() {
    if (_hasLoadedInitial) return;
    if (!mounted || widget.tabController?.index != 1) return;

    _hasLoadedInitial = true;

    // Context'i Future.microtask içinde kullan
    Future.microtask(() {
      if (!mounted) return;
      context.read<SosBloc>().add(LoadSosHistory());
    });
  }

  @override
  Widget build(BuildContext context) {
    return PremiumFeatureGate(
      featureName: 'Geçmiş SOS\'lar',
      description:
          'Geçmiş SOS çağrılarınızı görüntülemek için premium üyelik gereklidir.',
      showUpgradeOverlay: false,
      child: BlocListener<SosBloc, SosState>(
        listener: (context, state) {
          // SOS iptal/tamamlandıktan sonra geçmiş SOS'ları yeniden yükle
          // CRITICAL: Premium kullanıcılar için iptal edilen çağrılar geçmişe kaydedilir
          if (state is SosNoActiveCall ||
              state is SosCallCancelled ||
              state is SosCallCompleted) {
            // Veri bayatladı, bir sonraki girişte yeniden yükle
            _hasLoadedInitial = false;

            // Eğer şu an zaten geçmiş tabındaysak, hemen yükle
            if (widget.tabController?.index == 1 && mounted) {
              final bloc = context.read<SosBloc>();
              // Supabase güncellemesi için daha uzun gecikme (RLS ve transaction için)
              Future.delayed(const Duration(milliseconds: 1500), () {
                if (mounted && widget.tabController?.index == 1) {
                  debugPrint('🔄 [SOS History] İptal/tamamlama sonrası geçmiş yenileniyor...');
                  bloc.add(LoadSosHistory());
                  _hasLoadedInitial = true; // Yüklendi işaretle
                }
              });
            }
          }
        },
        child: BlocBuilder<SosBloc, SosState>(
          buildWhen: (previous, current) {
            // Tab 2 için sadece ilgili state'leri dinle
            if (current is SosActiveCallLoaded ||
                current is SosActiveCallWithNearbyLoaded ||
                current is SosNearbyCallsLoaded) {
              return false;
            }
            return true;
          },
          builder: (context, state) {
            if (state is SosLoading && state is! SosHistoryLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is SosError && state is! SosHistoryLoaded) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        context.read<SosBloc>().add(LoadSosHistory());
                      },
                      child: const Text('Tekrar Dene'),
                    ),
                  ],
                ),
              );
            }

            if (state is SosHistoryLoaded) {
              if (state.sosCalls.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Henüz geçmiş SOS çağrınız yok',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final sosCall = state.sosCalls[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: _buildSosHistoryCard(context, sosCall),
                        );
                      },
                      childCount: state.sosCalls.length,
                    ),
                  ),
                ],
              );
            }

            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  Widget _buildSosHistoryCard(BuildContext context, SosCallEntity sosCall) {
    final statusColor = _getStatusColor(sosCall.status);
    final statusText = sosCall.status.displayName;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.2),
          child: Icon(
            _getStatusIcon(sosCall.status),
            color: statusColor,
          ),
        ),
        title: Text(
          sosCall.userName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 12,
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${sosCall.location.latitude.toStringAsFixed(4)}, ${sosCall.location.longitude.toStringAsFixed(4)}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            if (sosCall.message != null && sosCall.message!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                sosCall.message!,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatDate(sosCall.createdAt),
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _formatTime(sosCall.createdAt),
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(SosStatus status) {
    switch (status) {
      case SosStatus.active:
        return Colors.red;
      case SosStatus.helpComing:
        return Colors.orange;
      case SosStatus.completed:
        return Colors.green;
      case SosStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(SosStatus status) {
    switch (status) {
      case SosStatus.active:
        return Icons.emergency;
      case SosStatus.helpComing:
        return Icons.directions_run;
      case SosStatus.completed:
        return Icons.check_circle;
      case SosStatus.cancelled:
        return Icons.cancel;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Bugün';
    } else if (difference.inDays == 1) {
      return 'Dün';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün önce';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

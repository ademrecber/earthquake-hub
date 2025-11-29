import 'package:flutter/material.dart';

import 'package:flutter/foundation.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import '../controllers/full_screen_alert_controller.dart';
import '../../../group_system/presentation/widgets/safety_status_widget.dart';
import '../../../group_system/data/services/group_earthquake_notification_manager.dart';
import '../../../group_system/group_system_injection.dart';
import '../../../group_system/domain/entities/family_group.dart';
import '../../../group_system/domain/repositories/group_repository.dart';
import '../../../auth/data/services/google_auth_service.dart';
import '../../../sos/presentation/widgets/emergency_sos_button.dart';

class FullScreenAlertPage extends StatefulWidget {
  const FullScreenAlertPage({super.key, required this.alert});

  final EarthquakeAlert alert;

  @override
  State<FullScreenAlertPage> createState() => _FullScreenAlertPageState();
}

class _FullScreenAlertPageState extends State<FullScreenAlertPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    FullScreenAlertController.instance.clearActiveAlert();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF8B0000),
                Color(0xFFD32F2F),
                Color(0xFFFF7043),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.white, size: 32),
                    const SizedBox(width: 8),
                    Text(
                      'ANLIK DEPREM UYARISI',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _buildPulseWave(),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'M${alert.earthquake.magnitude.toStringAsFixed(1)}',
                            style: theme.textTheme.displayLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            alert.earthquake.location,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${alert.distanceFromUserKm.toStringAsFixed(1)} km • ${alert.nearestLocationName}',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildSeverityChip(alert),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Safety Status Widget (grup üyeleri için)
              SafetyStatusWidget(
                earthquake: alert.earthquake,
                distanceKm: alert.distanceFromUserKm,
              ),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPulseWave() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final value = (_controller.value * 2) + 1;
        return Transform.scale(
          scale: value,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.1 / value),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeverityChip(EarthquakeAlert alert) {
    final color = alert.severity.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        alert.severity.displayName.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: () async {
              // Grup durumunu güncelle
              await _updateGroupSafetyStatus(
                context,
                SafetyStatus.safe,
              );
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'GÜVENDEYİM',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const SizedBox(height: 12),
          // Modüler SOS butonu
          const EmergencySosButton(),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Deprem detaylarını gör',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  /// Grup durumunu güncelle (tam ekran alert'ten)
  Future<void> _updateGroupSafetyStatus(
    BuildContext context,
    SafetyStatus status,
  ) async {
    try {
      final userId = GoogleAuthService.userId;
      if (userId == null || userId.isEmpty) return;

      final earthquakeManager =
          groupSystemLocator<GroupEarthquakeNotificationManager>();
      final repository = groupSystemLocator<GroupRepository>();

      // Kullanıcının gruplarını al
      final groups = await repository.getUserGroups(userId);
      if (groups.isEmpty) return;

      // Her grup için durumu güncelle
      for (final group in groups) {
        if (!group.isActive || !group.settings.earthquakeAlertsEnabled) {
          continue;
        }

        // Grup kriterlerine uygun mu kontrol et
        final meetsGroupCriteria =
            widget.alert.earthquake.magnitude >= group.settings.minMagnitude &&
                widget.alert.distanceFromUserKm <= group.settings.maxDistanceKm;

        if (meetsGroupCriteria) {
          // Durumu güncelle
          await earthquakeManager.updateMemberStatus(
            groupId: group.id,
            memberId: userId,
            earthquakeId: widget.alert.earthquake.id,
            status: status,
          );
        }
      }

      if (kDebugMode) {
        print('✅ Grup durumu güncellendi: $status');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup durumu güncelleme hatası: $e');
      }
    }
  }
}

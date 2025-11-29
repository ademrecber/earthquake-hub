import 'package:flutter/material.dart';
import '../../domain/entities/family_group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../../auth/data/services/google_auth_service.dart';
import '../../data/services/group_safety_status_service.dart';
import '../../group_system_injection.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';

/// Safety Status Widget - Tam ekran bildirimde "Ben iyiyim" ve "Yardım lazım" butonları
/// PROJECT_PLAN.md: Premium Features - Güvenlik Durumu Sistemi
class SafetyStatusWidget extends StatefulWidget {
  final EarthquakeEntity earthquake;
  final double distanceKm;

  const SafetyStatusWidget({
    super.key,
    required this.earthquake,
    required this.distanceKm,
  });

  @override
  State<SafetyStatusWidget> createState() => _SafetyStatusWidgetState();
}

class _SafetyStatusWidgetState extends State<SafetyStatusWidget> {
  bool _isLoading = false;
  List<FamilyGroup>? _userGroups;

  @override
  void initState() {
    super.initState();
    _loadUserGroups();
  }

  Future<void> _loadUserGroups() async {
    try {
      final userId = await _getUserId();
      if (userId == null) return;

      // Repository'den kullanıcının gruplarını al
      try {
        final repository = groupSystemLocator<GroupRepository>();
        final groups = await repository.getUserGroups(userId);
        
        if (mounted) {
          setState(() {
            _userGroups = groups;
          });
        }
      } catch (e) {
        // Repository bulunamadı veya hata oluştu
        if (mounted) {
          setState(() {
            _userGroups = [];
          });
        }
      }
    } catch (e) {
      // Hata durumunda sessizce devam et
    }
  }

  Future<String?> _getUserId() async {
    try {
      // Önce Firebase Auth'dan dene
      final firebaseUser = GoogleAuthService.userId;
      if (firebaseUser != null) return firebaseUser;

      // Fallback: Device ID
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<String?> _getUserName() async {
    try {
      final user = GoogleAuthService.currentUser;
      if (user?.displayName != null) {
        return user!.displayName;
      }
      // Fallback: Device name veya default
      return 'Kullanıcı';
    } catch (e) {
      return 'Kullanıcı';
    }
  }

  Future<void> _reportSafetyStatus({
    required String groupId,
    required SafetyStatus status,
  }) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final userId = await _getUserId();
      final userName = await _getUserName();
      
      if (userId == null || userName == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kullanıcı bilgisi alınamadı')),
          );
        }
        return;
      }

      // Safety Status Service kullan
      try {
        final safetyService = groupSystemLocator<GroupSafetyStatusService>();
        await safetyService.reportSafetyStatus(
          groupId: groupId,
          memberId: userId,
          memberName: userName,
          status: status,
          earthquakeId: widget.earthquake.id,
          notifyGroup: true,
        );
      } catch (e) {
        // Service bulunamadı veya hata oluştu
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Servis hatası: $e')),
          );
        }
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == SafetyStatus.safe 
                  ? '✅ Durumunuz grup üyelerine bildirildi' 
                  : '🆘 Yardım talebiniz grup üyelerine bildirildi',
            ),
            backgroundColor: status == SafetyStatus.safe ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Kullanıcının grubu yoksa widget'ı gösterme
    if (_userGroups == null || _userGroups!.isEmpty) {
      return const SizedBox.shrink();
    }

    // Grup kriterlerine göre kontrol et
    final hasMatchingGroup = _userGroups!.any((group) {
      if (!group.isActive) return false;
      final settings = group.settings;
      return widget.earthquake.magnitude >= settings.minMagnitude &&
          widget.distanceKm <= settings.maxDistanceKm;
    });

    if (!hasMatchingGroup) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Grup Üyelerine Durum Bildir',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          // Tüm gruplara durum bildir
                          for (final group in _userGroups!) {
                            if (group.isActive) {
                              final settings = group.settings;
                              if (widget.earthquake.magnitude >= settings.minMagnitude &&
                                  widget.distanceKm <= settings.maxDistanceKm) {
                                await _reportSafetyStatus(
                                  groupId: group.id,
                                  status: SafetyStatus.safe,
                                );
                              }
                            }
                          }
                        },
                  icon: const Icon(Icons.check_circle, color: Colors.white),
                  label: const Text(
                    'Ben İyiyim',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          // Tüm gruplara durum bildir
                          for (final group in _userGroups!) {
                            if (group.isActive) {
                              final settings = group.settings;
                              if (widget.earthquake.magnitude >= settings.minMagnitude &&
                                  widget.distanceKm <= settings.maxDistanceKm) {
                                await _reportSafetyStatus(
                                  groupId: group.id,
                                  status: SafetyStatus.needHelp,
                                );
                              }
                            }
                          }
                        },
                  icon: const Icon(Icons.warning, color: Colors.white),
                  label: const Text(
                    'Yardım Lazım',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


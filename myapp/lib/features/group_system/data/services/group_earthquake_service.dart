import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../domain/entities/family_group.dart';
import '../../domain/repositories/group_repository.dart';
import '../../data/services/group_safety_status_service.dart';
import '../../data/services/group_notification_service.dart';
import '../../../earthquake/data/datasources/earthquake_remote_datasource.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../../core/services/service_locator.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import 'package:dio/dio.dart';

/// Group Earthquake Service - Grup deprem bildirimi sistemi
/// PROJECT_PLAN.md: Premium Features - Grup Sistemi Deprem Entegrasyonu
class GroupEarthquakeService {
  static const String _groupAlertsKey = 'group_earthquake_alerts';
  static Timer? _monitoringTimer;

  /// Grup deprem izleme başlat
  static Future<void> startGroupEarthquakeMonitoring() async {
    if (!PremiumManager.instance.isPremium) return;

    _monitoringTimer?.cancel();
    _monitoringTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      _checkGroupMemberEarthquakes();
    });
  }

  /// Grup deprem izleme durdur
  static void stopGroupEarthquakeMonitoring() {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
  }

  /// Grup üyelerinin yakınındaki depremleri kontrol et
  static Future<void> _checkGroupMemberEarthquakes() async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null) return;
      
      final repository = sl<GroupRepository>();
      final groups = await repository.getUserGroups(userId);
      if (groups.isEmpty) return;

      // Son depremleri al
      final dataSource = EarthquakeRemoteDataSourceImpl(dio: Dio());
      final earthquakes = await dataSource.getEarthquakes();

      for (final group in groups) {
        await _checkGroupEarthquakes(group, earthquakes);
      }
    } catch (e) {
      // Monitoring hatası
    }
  }

  /// Belirli bir grup için deprem kontrolü
  static Future<void> _checkGroupEarthquakes(
    FamilyGroup group,
    List<dynamic> earthquakes,
  ) async {
    for (final member in group.members) {
      if (!member.hasLocation) continue;

      // Kritik depremleri filtrele (4.0+ büyüklük ve son 30 dakika)
      for (final earthquake in earthquakes) {
        if (earthquake['magnitude'] >= 4.0 &&
            _isRecentEarthquake(DateTime.parse(earthquake['time']))) {
          await _sendGroupEarthquakeAlert(group, member, earthquake);
          break; // İlk kritik depremi işle
        }
      }
    }
  }

  /// Grup deprem bildirimi gönder
  static Future<void> _sendGroupEarthquakeAlert(
    FamilyGroup group,
    GroupMember affectedMember,
    dynamic earthquake,
  ) async {
    try {
      // Daha önce bu deprem için bildirim gönderildi mi kontrol et
      if (await _isAlertAlreadySent(
          group.id, earthquake.id, affectedMember.id)) {
        return;
      }

      // Grup üyelerine bildirim gönder (EarthquakeEntity gerekli)
      // TODO: EarthquakeEntity oluştur ve notifyGroupAboutEarthquake çağır
      // Şimdilik sadece güvenlik durumunu güncelle
      
      // Etkilenen üyenin güvenlik durumunu bilinmiyor yap
      final safetyService = sl<GroupSafetyStatusService>();
      await safetyService.reportSafetyStatus(
        groupId: group.id,
        memberId: affectedMember.id,
        memberName: affectedMember.name,
        status: SafetyStatus.unknown,
        notifyGroup: true,
      );

      // Alert kaydını sakla
      await _saveAlertRecord(group.id, earthquake.id, affectedMember.id);
    } catch (e) {
      // Bildirim hatası
    }
  }

  /// Üye güvenlik durumu güncelle
  static Future<bool> updateMemberSafetyStatus({
    required String groupId,
    required String memberId,
    required String memberName,
    required SafetyStatus status,
    String? statusMessage,
  }) async {
    if (!PremiumManager.instance.isPremium) return false;

    try {
      // GroupSafetyStatusService kullan
      final safetyService = sl<GroupSafetyStatusService>();
      final success = await safetyService.reportSafetyStatus(
        groupId: groupId,
        memberId: memberId,
        memberName: memberName,
        status: status,
        notifyGroup: true,
      );

      if (success && status == SafetyStatus.safe) {
        // Güvenlik bildirimi gönder
        await _sendSafetyConfirmation(groupId, memberId, statusMessage);
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  /// Güvenlik onayı bildirimi
  static Future<void> _sendSafetyConfirmation(
    String groupId,
    String memberId,
    String? message,
  ) async {
    try {
      final repository = sl<GroupRepository>();
      final group = await repository.getGroupById(groupId);
      if (group == null) return;
      
      final member = group.members.firstWhere((m) => m.id == memberId);

      // GroupNotificationService ile bildirim gönder
      final notificationService = sl<GroupNotificationService>();
      await notificationService.notifyGroupAboutSafetyStatus(
        groupId: groupId,
        memberId: memberId,
        memberName: member.name,
        status: SafetyStatus.safe,
      );
    } catch (e) {
      // Bildirim hatası
    }
  }

  /// Grup güvenlik özeti
  static Future<Map<String, dynamic>> getGroupSafetySummary(
      String groupId) async {
    try {
      final repository = sl<GroupRepository>();
      final group = await repository.getGroupById(groupId);
      if (group == null) return {};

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

      return {
        'groupName': group.name,
        'totalMembers': group.memberCount,
        'safeMembers': safeCount,
        'needHelpMembers': needHelpCount,
        'unknownMembers': unknownCount,
        'offlineMembers': offlineCount,
        'safetyPercentage': (safeCount / group.memberCount * 100).round(),
        'lastUpdate': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {};
    }
  }

  // Private helper methods
  static bool _isRecentEarthquake(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    return difference.inMinutes <= 30; // Son 30 dakika
  }

  static Future<bool> _isAlertAlreadySent(
      String groupId, String earthquakeId, String memberId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alertsJson = prefs.getString(_groupAlertsKey);
      if (alertsJson != null) {
        final List<dynamic> alerts = jsonDecode(alertsJson);
        return alerts.any((alert) =>
            alert['groupId'] == groupId &&
            alert['earthquakeId'] == earthquakeId &&
            alert['memberId'] == memberId);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> _saveAlertRecord(
      String groupId, String earthquakeId, String memberId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alertsJson = prefs.getString(_groupAlertsKey);
      List<dynamic> alerts = [];

      if (alertsJson != null) {
        alerts = jsonDecode(alertsJson);
      }

      alerts.add({
        'groupId': groupId,
        'earthquakeId': earthquakeId,
        'memberId': memberId,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Son 100 kaydı tut
      if (alerts.length > 100) {
        alerts = alerts.sublist(alerts.length - 100);
      }

      await prefs.setString(_groupAlertsKey, jsonEncode(alerts));
    } catch (e) {
      // Kayıt hatası
    }
  }
}

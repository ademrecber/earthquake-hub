import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/family_group.dart';

/// Group Earthquake Local Storage - Yerel deprem verileri
/// Firebase'i yormamak için yerelde tutuyoruz
class GroupEarthquakeLocalStorage {
  static const String _keyPrefix = 'group_earthquake_';
  static const String _processedKey = '${_keyPrefix}processed';
  static const String _memberStatusKey = '${_keyPrefix}member_status';

  /// İşlenmiş depremleri kaydet
  static Future<void> markEarthquakeProcessed({
    required String groupId,
    required String earthquakeId,
    required String memberId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_processedKey$groupId';
      final processed = prefs.getStringList(key) ?? [];
      final entry = '$earthquakeId:$memberId';
      if (!processed.contains(entry)) {
        processed.add(entry);
        // Son 100 kaydı tut
        if (processed.length > 100) {
          processed.removeRange(0, processed.length - 100);
        }
        await prefs.setStringList(key, processed);
      }
    } catch (e) {
      // Hata durumunda sessizce geç
    }
  }

  /// Deprem işlenmiş mi kontrol et
  static Future<bool> isEarthquakeProcessed({
    required String groupId,
    required String earthquakeId,
    required String memberId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_processedKey$groupId';
      final processed = prefs.getStringList(key) ?? [];
      final entry = '$earthquakeId:$memberId';
      return processed.contains(entry);
    } catch (e) {
      return false;
    }
  }

  /// Üye durumunu kaydet (bilinmiyor, iyi, yardım lazım)
  static Future<void> saveMemberStatus({
    required String groupId,
    required String memberId,
    required String earthquakeId,
    required SafetyStatus status,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_memberStatusKey$groupId';
      final statusMap = prefs.getString(key);
      Map<String, dynamic> statuses = {};
      if (statusMap != null) {
        statuses = jsonDecode(statusMap) as Map<String, dynamic>;
      }
      statuses['$memberId:$earthquakeId'] = {
        'status': status.name,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      await prefs.setString(key, jsonEncode(statuses));
    } catch (e) {
      // Hata durumunda sessizce geç
    }
  }

  /// Üye durumunu getir
  static Future<SafetyStatus?> getMemberStatus({
    required String groupId,
    required String memberId,
    required String earthquakeId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_memberStatusKey$groupId';
      final statusMap = prefs.getString(key);
      if (statusMap == null) return null;
      final statuses = jsonDecode(statusMap) as Map<String, dynamic>;
      final entry = statuses['$memberId:$earthquakeId'];
      if (entry == null) return null;
      final statusStr = entry['status'] as String;
      return SafetyStatus.values.firstWhere(
        (s) => s.name == statusStr,
        orElse: () => SafetyStatus.unknown,
      );
    } catch (e) {
      return null;
    }
  }

  /// Durumu bilinmeyen üyeleri getir (10 dakika hatırlatma için)
  static Future<List<String>> getMembersWithUnknownStatus({
    required String groupId,
    required String earthquakeId,
    required Duration maxAge,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_memberStatusKey$groupId';
      final statusMap = prefs.getString(key);
      if (statusMap == null) return [];
      final statuses = jsonDecode(statusMap) as Map<String, dynamic>;
      final now = DateTime.now();
      final List<String> unknownMembers = [];

      for (final entry in statuses.entries) {
        final keyParts = entry.key.split(':');
        if (keyParts.length != 2) continue;
        final memberId = keyParts[0];
        final eqId = keyParts[1];
        if (eqId != earthquakeId) continue;

        final data = entry.value as Map<String, dynamic>;
        final statusStr = data['status'] as String;
        if (statusStr == SafetyStatus.unknown.name) {
          final updatedAtStr = data['updatedAt'] as String?;
          if (updatedAtStr != null) {
            try {
              final updatedAt = DateTime.parse(updatedAtStr);
              final age = now.difference(updatedAt);
              if (age >= maxAge) {
                unknownMembers.add(memberId);
              }
            } catch (e) {
              // Parse hatası - bilinmiyor say
              unknownMembers.add(memberId);
            }
          } else {
            unknownMembers.add(memberId);
          }
        }
      }

      return unknownMembers;
    } catch (e) {
      return [];
    }
  }

  /// Eski kayıtları temizle (10 günden eski)
  static Future<void> cleanupOldRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys();
      final now = DateTime.now();
      final maxAge = const Duration(days: 10);

      for (final key in allKeys) {
        if (!key.startsWith(_keyPrefix)) continue;
        if (key.startsWith(_processedKey)) {
          // İşlenmiş depremler - basit liste, temizleme gerekmez
          continue;
        }
        if (key.startsWith(_memberStatusKey)) {
          // Üye durumları - eski kayıtları temizle
          final statusMap = prefs.getString(key);
          if (statusMap == null) continue;
          final statuses = jsonDecode(statusMap) as Map<String, dynamic>;
          final cleanedStatuses = <String, dynamic>{};

          for (final entry in statuses.entries) {
            final data = entry.value as Map<String, dynamic>;
            final updatedAtStr = data['updatedAt'] as String?;
            if (updatedAtStr != null) {
              try {
                final updatedAt = DateTime.parse(updatedAtStr);
                final age = now.difference(updatedAt);
                if (age < maxAge) {
                  cleanedStatuses[entry.key] = entry.value;
                }
              } catch (e) {
                // Parse hatası - tut
                cleanedStatuses[entry.key] = entry.value;
              }
            } else {
              // Tarih yok - tut
              cleanedStatuses[entry.key] = entry.value;
            }
          }

          await prefs.setString(key, jsonEncode(cleanedStatuses));
        }
      }
    } catch (e) {
      // Hata durumunda sessizce geç
    }
  }
}


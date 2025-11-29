import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../domain/entities/group_qr_code.dart';

import '../../../../core/premium/premium_manager.dart';

/// QR Code Service - QR kod yönetim sistemi
/// PROJECT_PLAN.md: Premium Features - QR Kod Davet Sistemi
class QRCodeService {
  static const String _qrCodesKey = 'group_qr_codes';
  static const String _activeQRKey = 'active_group_qr';

  /// Grup için QR kod oluştur (sadece premium)
  static Future<GroupQRCode?> generateGroupQRCode({
    required String groupId,
    required String groupName,
    required String ownerName,
    required String ownerId,
    required int memberCount,
  }) async {
    if (!PremiumManager.instance.isPremium) return null;

    try {
      // Güvenlik token oluştur
      final securityToken = _generateSecurityToken();
      
      // 7 gün geçerlilik
      final expiryDate = DateTime.now().add(const Duration(days: 7));

      final qrCode = GroupQRCode(
        groupId: groupId,
        groupName: groupName,
        ownerName: ownerName,
        ownerId: ownerId,
        memberCount: memberCount,
        createdAt: DateTime.now(),
        expiryDate: expiryDate,
        securityToken: securityToken,
      );

      // QR kodu kaydet
      await _saveQRCode(qrCode);
      await _setActiveQRCode(qrCode);

      return qrCode;
    } catch (e) {
      return null;
    }
  }

  /// Aktif QR kodu al
  static Future<GroupQRCode?> getActiveQRCode(String groupId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeQRJson = prefs.getString('${_activeQRKey}_$groupId');
      
      if (activeQRJson != null) {
        final qrCode = GroupQRCode.fromJson(jsonDecode(activeQRJson));
        
        // Geçerlilik kontrolü
        if (qrCode.isValid) {
          return qrCode;
        } else {
          // Süresi dolmuş QR kodu temizle
          await _clearActiveQRCode(groupId);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// QR kod string'ini doğrula
  static Future<GroupQRCode?> validateQRCode(String qrData) async {
    try {
      final qrCode = GroupQRCode.fromQRString(qrData);
      if (qrCode == null) return null;

      // Geçerlilik kontrolü
      if (!qrCode.isValid) return null;

      // Kayıtlı QR kodlardan kontrol et
      final savedQRCode = await _getQRCodeByToken(qrCode.securityToken);
      return savedQRCode;
    } catch (e) {
      return null;
    }
  }

  /// QR kodu yenile (7 gün uzat)
  static Future<GroupQRCode?> refreshQRCode(String groupId) async {
    if (!PremiumManager.instance.isPremium) return null;

    try {
      final currentQR = await getActiveQRCode(groupId);
      if (currentQR == null) return null;

      // Yeni QR kod oluştur
      return await generateGroupQRCode(
        groupId: currentQR.groupId,
        groupName: currentQR.groupName,
        ownerName: currentQR.ownerName,
        ownerId: currentQR.ownerId,
        memberCount: currentQR.memberCount,
      );
    } catch (e) {
      return null;
    }
  }

  /// QR kodu deaktif et
  static Future<bool> deactivateQRCode(String groupId) async {
    try {
      final qrCode = await getActiveQRCode(groupId);
      if (qrCode == null) return false;

      // Deaktif QR kod kaydet
      final deactivatedQR = qrCode.copyWith(isActive: false);
      await _saveQRCode(deactivatedQR);
      await _clearActiveQRCode(groupId);

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Grup QR kod geçmişi
  static Future<List<GroupQRCode>> getQRCodeHistory(String groupId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final qrCodesJson = prefs.getString(_qrCodesKey);
      
      if (qrCodesJson != null) {
        final List<dynamic> qrCodesList = jsonDecode(qrCodesJson);
        return qrCodesList
            .map((json) => GroupQRCode.fromJson(json))
            .where((qr) => qr.groupId == groupId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// QR kod istatistikleri
  static Future<Map<String, dynamic>> getQRCodeStats(String groupId) async {
    try {
      final history = await getQRCodeHistory(groupId);
      final activeQR = await getActiveQRCode(groupId);

      return {
        'totalGenerated': history.length,
        'activeQR': activeQR != null,
        'remainingDays': activeQR?.remainingDays ?? 0,
        'lastGenerated': history.isNotEmpty 
            ? history.first.createdAt.toIso8601String() 
            : null,
        'expiryDate': activeQR?.expiryDate.toIso8601String(),
      };
    } catch (e) {
      return {};
    }
  }

  // Private helper methods
  static String _generateSecurityToken() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(16, (index) => chars[random.nextInt(chars.length)])
        .join();
  }

  static Future<void> _saveQRCode(GroupQRCode qrCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final qrCodesJson = prefs.getString(_qrCodesKey);
      List<dynamic> qrCodes = [];

      if (qrCodesJson != null) {
        qrCodes = jsonDecode(qrCodesJson);
      }

      qrCodes.add(qrCode.toJson());

      // Son 50 QR kodu tut
      if (qrCodes.length > 50) {
        qrCodes = qrCodes.sublist(qrCodes.length - 50);
      }

      await prefs.setString(_qrCodesKey, jsonEncode(qrCodes));
    } catch (e) {
      // Kayıt hatası
    }
  }

  static Future<void> _setActiveQRCode(GroupQRCode qrCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '${_activeQRKey}_${qrCode.groupId}',
        jsonEncode(qrCode.toJson()),
      );
    } catch (e) {
      // Kayıt hatası
    }
  }

  static Future<void> _clearActiveQRCode(String groupId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('${_activeQRKey}_$groupId');
    } catch (e) {
      // Temizleme hatası
    }
  }

  static Future<GroupQRCode?> _getQRCodeByToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final qrCodesJson = prefs.getString(_qrCodesKey);
      
      if (qrCodesJson != null) {
        final List<dynamic> qrCodesList = jsonDecode(qrCodesJson);
        for (final json in qrCodesList) {
          final qrCode = GroupQRCode.fromJson(json);
          if (qrCode.securityToken == token && qrCode.isValid) {
            return qrCode;
          }
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
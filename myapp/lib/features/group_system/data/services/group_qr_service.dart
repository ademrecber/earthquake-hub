import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/group_qr_code.dart';
import '../../domain/repositories/group_repository.dart';

/// Group QR Service - Günlük yenilenen QR kod yönetimi
/// PROJECT_PLAN.md: Premium Features - QR Kod Tabanlı Grup Sistemi
class GroupQRService {
  final GroupRepository _repository;

  GroupQRService({required GroupRepository repository}) : _repository = repository;

  /// QR kod oluştur veya mevcut geçerli QR'ı döndür
  /// Günlük yenilenen sistem: 24 saat geçerli
  Future<GroupQRCode> getOrGenerateQRCode({
    required String groupId,
    required String adminId,
  }) async {
    try {
      // Mevcut QR kod var mı kontrol et
      final currentQR = await _repository.getCurrentQRCode(groupId);
      
      if (currentQR != null && currentQR.isValid) {
        // Geçerli QR kod var, döndür
        return currentQR;
      }

      // Yeni QR kod oluştur (günlük yenileme)
      return await _repository.generateQRCode(
        groupId: groupId,
        adminId: adminId,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ QR kod oluşturma hatası: $e');
      }
      rethrow;
    }
  }

  /// QR kod widget'ı oluştur (UI için)
  Future<QrImageView?> generateQRWidget({
    required String groupId,
    required String adminId,
    double size = 200,
  }) async {
    try {
      final qrCode = await getOrGenerateQRCode(
        groupId: groupId,
        adminId: adminId,
      );

      return QrImageView(
        data: qrCode.qrCodeData,
        version: QrVersions.auto,
        size: size,
        backgroundColor: Colors.white,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ QR widget oluşturma hatası: $e');
      }
      return null;
    }
  }

  /// QR kod geçerliliğini kontrol et
  Future<bool> validateQRCode(String qrData) async {
    try {
      final qrCode = GroupQRCode.fromQRString(qrData);
      if (qrCode == null) return false;

      // Firestore'dan doğrula
      final group = await _repository.getGroupById(qrCode.groupId);
      if (group == null) return false;

      final currentQR = await _repository.getCurrentQRCode(qrCode.groupId);
      if (currentQR == null) return false;

      // Token ve expiry kontrolü
      return currentQR.securityToken == qrCode.securityToken &&
          currentQR.isValid;
    } catch (e) {
      return false;
    }
  }

  /// QR kod geçerliliğini iptal et (grup kurucusu için)
  Future<bool> invalidateQRCode({
    required String groupId,
    required String adminId,
  }) async {
    try {
      return await _repository.invalidateQRCode(groupId, adminId);
    } catch (e) {
      return false;
    }
  }
}


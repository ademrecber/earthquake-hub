import 'package:permission_handler/permission_handler.dart' as ph;
import '../../domain/entities/permission_entity.dart';

/// İzin servisi - permission_handler ile çalışır
class PermissionService {
  /// PermissionType'dan Permission'a çevir
  ph.Permission _getPermission(PermissionType type) {
    switch (type) {
      case PermissionType.location:
        return ph.Permission.location;
      case PermissionType.notification:
        return ph.Permission.notification;
    }
  }

  /// İzin durumunu kontrol et
  Future<PermissionStatus> checkStatus(PermissionType type) async {
    try {
      final permission = _getPermission(type);
      final status = await permission.status;
      
      return _mapStatus(status);
    } catch (e) {
      return PermissionStatus.denied;
    }
  }

  /// İzin iste
  Future<PermissionStatus> request(PermissionType type) async {
    try {
      final permission = _getPermission(type);
      final status = await permission.request();
      
      return _mapStatus(status);
    } catch (e) {
      return PermissionStatus.denied;
    }
  }

  /// permission_handler PermissionStatus'u PermissionEntity.PermissionStatus'a çevir
  PermissionStatus _mapStatus(ph.PermissionStatus status) {
    switch (status) {
      case ph.PermissionStatus.granted:
        return PermissionStatus.granted;
      case ph.PermissionStatus.denied:
        return PermissionStatus.denied;
      case ph.PermissionStatus.permanentlyDenied:
        return PermissionStatus.permanentlyDenied;
      case ph.PermissionStatus.restricted:
        return PermissionStatus.restricted;
      case ph.PermissionStatus.limited:
        return PermissionStatus.limited;
      case ph.PermissionStatus.provisional:
        return PermissionStatus.granted; // Provisional = geçici olarak verilmiş, granted sayılır
    }
  }

  /// İzin başlığı
  String getTitle(PermissionType type) {
    switch (type) {
      case PermissionType.location:
        return 'Konum İzni';
      case PermissionType.notification:
        return 'Bildirim İzni';
    }
  }

  /// İzin açıklaması
  String getDescription(PermissionType type) {
    switch (type) {
      case PermissionType.location:
        return 'Yakındaki depremleri tespit etmek için konum izni gereklidir.';
      case PermissionType.notification:
        return 'Deprem uyarılarını almak için bildirim izni gereklidir.';
    }
  }
}


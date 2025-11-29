import '../entities/permission_entity.dart';

/// İzin repository interface
abstract class PermissionRepository {
  /// Tüm izinlerin durumunu al
  Future<List<PermissionEntity>> getAllPermissions();

  /// Belirli bir iznin durumunu al
  Future<PermissionEntity> getPermission(PermissionType type);

  /// İzin iste
  Future<PermissionStatus> requestPermission(PermissionType type);

  /// Tüm izinlerin durumunu kontrol et ve güncelle
  Future<void> refreshPermissions();
}


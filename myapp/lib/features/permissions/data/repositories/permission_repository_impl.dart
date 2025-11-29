import '../../domain/entities/permission_entity.dart';
import '../../domain/repositories/permission_repository.dart';
import '../services/permission_service.dart';

/// İzin repository implementation
class PermissionRepositoryImpl implements PermissionRepository {
  final PermissionService _permissionService;

  PermissionRepositoryImpl({PermissionService? permissionService})
      : _permissionService = permissionService ?? PermissionService();

  @override
  Future<List<PermissionEntity>> getAllPermissions() async {
    final permissions = <PermissionEntity>[];

    for (final type in PermissionType.values) {
      final status = await _permissionService.checkStatus(type);
      permissions.add(PermissionEntity(
        type: type,
        status: status,
        title: _permissionService.getTitle(type),
        description: _permissionService.getDescription(type),
        isRequired: true, // Tüm izinler gerekli
      ));
    }

    return permissions;
  }

  @override
  Future<PermissionEntity> getPermission(PermissionType type) async {
    final status = await _permissionService.checkStatus(type);
    return PermissionEntity(
      type: type,
      status: status,
      title: _permissionService.getTitle(type),
      description: _permissionService.getDescription(type),
      isRequired: true,
    );
  }

  @override
  Future<PermissionStatus> requestPermission(PermissionType type) async {
    return await _permissionService.request(type);
  }

  @override
  Future<void> refreshPermissions() async {
    // Durumları güncellemek için getAllPermissions çağrılır
    await getAllPermissions();
  }
}


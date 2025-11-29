import 'package:flutter/material.dart';
import '../../domain/entities/permission_entity.dart';
import '../../domain/repositories/permission_repository.dart';
import '../../data/repositories/permission_repository_impl.dart';
import '../widgets/permission_item_widget.dart';

/// Gerekli İzinler Sayfası
/// Settings'ten açılır, tüm izinlerin durumunu gösterir
class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  final PermissionRepository _repository = PermissionRepositoryImpl();
  List<PermissionEntity> _permissions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    setState(() => _isLoading = true);
    try {
      final permissions = await _repository.getAllPermissions();
      setState(() {
        _permissions = permissions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestPermission(PermissionType type) async {
    try {
      await _repository.requestPermission(type);
      await _loadPermissions(); // Durumu yenile
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('İzin durumu güncellendi'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İzin isteği başarısız: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gerekli İzinler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPermissions,
            tooltip: 'Yenile',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _permissions.isEmpty
              ? const Center(child: Text('İzin bulunamadı'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Uygulamanın çalışması için aşağıdaki izinlerin verilmesi gereklidir:',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ..._permissions.map(
                      (permission) => PermissionItemWidget(
                        permission: permission,
                        onRequest: () => _requestPermission(permission.type),
                      ),
                    ),
                  ],
                ),
    );
  }
}


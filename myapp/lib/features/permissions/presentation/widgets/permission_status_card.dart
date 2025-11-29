import 'package:flutter/material.dart';
import '../../domain/entities/permission_entity.dart';
import '../../domain/repositories/permission_repository.dart';
import '../../data/repositories/permission_repository_impl.dart';

/// Dashboard'da gösterilecek izin durumu kartı
class PermissionStatusCard extends StatefulWidget {
  final VoidCallback? onTap;

  const PermissionStatusCard({
    super.key,
    this.onTap,
  });

  @override
  State<PermissionStatusCard> createState() => _PermissionStatusCardState();
}

class _PermissionStatusCardState extends State<PermissionStatusCard> {
  final PermissionRepository _repository = PermissionRepositoryImpl();
  List<PermissionEntity> _permissions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    try {
      final permissions = await _repository.getAllPermissions();
      if (mounted) {
        setState(() {
          _permissions = permissions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool get _allGranted => _permissions.every((p) => p.isGranted);
  bool get _hasDenied => _permissions.any((p) => !p.isGranted);

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Dark mode için uygun renkler
    final backgroundColor = _allGranted
        ? (isDark ? Colors.green.shade900.withValues(alpha: 0.3) : Colors.green.shade50)
        : (isDark ? Colors.orange.shade900.withValues(alpha: 0.3) : Colors.orange.shade50);
    
    final iconColor = _allGranted
        ? (isDark ? Colors.green.shade300 : Colors.green)
        : (isDark ? Colors.orange.shade300 : Colors.orange);
    
    final textColor = _allGranted
        ? (isDark ? Colors.green.shade200 : Colors.green.shade700)
        : (isDark ? Colors.orange.shade200 : Colors.orange.shade700);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: backgroundColor,
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _allGranted ? Icons.check_circle : Icons.warning,
                    color: iconColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Uygulamanın çalışması için tüm izinlerin açık olması gerek',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._permissions.map((permission) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          permission.isGranted ? Icons.check : Icons.close,
                          size: 16,
                          color: permission.isGranted
                              ? (isDark ? Colors.green.shade300 : Colors.green)
                              : (isDark ? Colors.red.shade300 : Colors.red),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            permission.title,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
              if (_hasDenied && widget.onTap != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: widget.onTap,
                  child: const Text('İzinler'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


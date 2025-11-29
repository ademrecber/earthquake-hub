import 'package:flutter/material.dart';
import '../../domain/entities/permission_entity.dart';

/// İzin öğesi widget'ı
class PermissionItemWidget extends StatelessWidget {
  final PermissionEntity permission;
  final VoidCallback onRequest;

  const PermissionItemWidget({
    super.key,
    required this.permission,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // İzin ikonu
            Icon(
              _getIcon(permission.type),
              size: 32,
              color: permission.isGranted ? Colors.green : Colors.orange,
            ),
            const SizedBox(width: 16),
            // İzin bilgileri
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    permission.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    permission.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Durum göstergesi
            if (permission.isGranted)
              const Icon(Icons.check_circle, color: Colors.green, size: 28)
            else
              ElevatedButton(
                onPressed: permission.canRequest ? onRequest : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text('İzin Ver'),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(PermissionType type) {
    switch (type) {
      case PermissionType.location:
        return Icons.location_on;
      case PermissionType.notification:
        return Icons.notifications;
    }
  }
}


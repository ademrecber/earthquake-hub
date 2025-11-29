import 'package:flutter/material.dart';
import '../../domain/entities/group_qr_code.dart';
import '../../../../core/utils/app_localizations.dart';

/// Group Permission Dialog - Grup katılım izin dialog'u
/// PROJECT_PLAN.md: Premium Features - İzin ve Güvenlik Sistemi
class GroupPermissionDialog extends StatefulWidget {
  final GroupQRCode qrCode;

  const GroupPermissionDialog({
    super.key,
    required this.qrCode,
  });

  @override
  State<GroupPermissionDialog> createState() => _GroupPermissionDialogState();
}

class _GroupPermissionDialogState extends State<GroupPermissionDialog> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return AlertDialog(
      title: _buildTitle(),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildGroupInfo(),
            const SizedBox(height: 8),
            const Text('Tüm izinleri kabul ederek gruba katılın'),
          ],
        ),
      ),
      actions: _buildActions(context, localizations),
    );
  }

  Widget _buildTitle() {
    return Row(
      children: [
        Icon(Icons.group_add, color: Colors.blue.shade600),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Gruba Katıl',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildGroupInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.qrCode.groupName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Grup Sahibi: ${widget.qrCode.ownerName}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            'Üye Sayısı: ${widget.qrCode.memberCount}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }



  List<Widget> _buildActions(BuildContext context, AppLocalizations localizations) {
    return [
      TextButton(
        onPressed: _isProcessing ? null : () => Navigator.pop(context, false),
        child: const Text('İptal'),
      ),
      ElevatedButton(
        onPressed: !_isProcessing ? () => _joinGroup(context) : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade600,
        ),
        child: _isProcessing
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Katıl'),
      ),
    ];
  }

  Future<void> _joinGroup(BuildContext context) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      // Grup katılım işlemi (service'den)
      // await GroupService.joinGroup(widget.qrCode.groupId, GroupJoinPermissions(
      //   shareLocation: _shareLocation,
      //   shareProfile: _shareProfile,
      //   earthquakeAlerts: _earthquakeAlerts,
      //   emergencyContact: _emergencyContact,
      //   safetyStatus: _safetyStatus,
      //   consentDate: DateTime.now(),
      //   userId: 'current_user_id',
      //   groupId: widget.qrCode.groupId,
      // ));

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gruba katılım hatası: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }
}
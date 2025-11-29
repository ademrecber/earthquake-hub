import 'package:flutter/material.dart';
import '../../../../core/utils/app_localizations.dart';
import '../widgets/qr_scanner_widget.dart';
import '../widgets/group_permission_dialog.dart';
import '../../data/services/qr_code_service.dart';

/// Group Join Page - QR kod ile gruba katılma sayfası
/// PROJECT_PLAN.md: Premium Features - QR Kod Tarama ve Katılım
class GroupJoinPage extends StatefulWidget {
  const GroupJoinPage({super.key});

  @override
  State<GroupJoinPage> createState() => _GroupJoinPageState();
}

class _GroupJoinPageState extends State<GroupJoinPage> {
  bool _isScanning = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.translate(
            'join_group', localizations.languageCode)),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Bilgi kartı
          _buildInfoCard(context, localizations),

          // QR Scanner
          Expanded(
            child: _buildQRScanner(context),
          ),

          // Alt bilgi
          _buildBottomInfo(context, localizations),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context, AppLocalizations localizations) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue.shade600),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.translate(
                    'how_to_join', localizations.languageCode),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.translate(
                'qr_scan_instructions', localizations.languageCode),
            style: TextStyle(
              fontSize: 14,
              color: Colors.blue.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRScanner(BuildContext context) {
    if (_isScanning) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // QR Scanner Widget
          QRScannerWidget(
            onQRScanned: _handleQRScanned,
            onError: _handleScanError,
          ),

          const SizedBox(height: 20),

          // Hata mesajı
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomInfo(
      BuildContext context, AppLocalizations localizations) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.security, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                AppLocalizations.translate(
                    'secure_qr_system', localizations.languageCode),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.translate(
                'qr_privacy_note', localizations.languageCode),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleQRScanned(String qrData) async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    try {
      // QR kodu doğrula
      final qrCode = await QRCodeService.validateQRCode(qrData);

      if (qrCode == null) {
        setState(() {
          _errorMessage = AppLocalizations.translate(
              'invalid_qr_code', AppLocalizations.of(context).languageCode);
        });
        return;
      }

      // İzin dialog'unu göster
      if (mounted) {
        final result = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => GroupPermissionDialog(
            qrCode: qrCode,
          ),
        );

        if (result == true) {
          // Başarılı katılım
          if (mounted) {
            Navigator.pop(context, true);
            _showSuccessMessage();
          }
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = AppLocalizations.translate(
            'qr_scan_error', AppLocalizations.of(context).languageCode);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  void _handleScanError(String error) {
    setState(() {
      _errorMessage = error;
      _isScanning = false;
    });
  }

  void _showSuccessMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.translate(
              'group_join_success', AppLocalizations.of(context).languageCode),
        ),
        backgroundColor: Colors.green.shade600,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

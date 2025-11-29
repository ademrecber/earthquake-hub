import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../group_system/presentation/widgets/modern_groups_list_widget.dart';
import '../../../group_system/presentation/pages/modern_create_group_page.dart';
import '../../../group_system/presentation/widgets/modern_qr_scanner_widget.dart';
import '../../../group_system/presentation/bloc/group_bloc.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';
import '../../../../core/services/service_locator.dart';

/// Premium Groups Widget - Dashboard'da aile grupları sekmesi
/// Modern grup sistemine entegre edildi
/// PROJECT_PLAN.md: Premium Features - Grup Sistemi Dashboard Entegrasyonu
class PremiumGroupsWidget extends StatefulWidget {
  const PremiumGroupsWidget({super.key});

  @override
  State<PremiumGroupsWidget> createState() => _PremiumGroupsWidgetState();
}

class _PremiumGroupsWidgetState extends State<PremiumGroupsWidget> {
  late final GroupBloc _groupBloc;

  @override
  void initState() {
    super.initState();
    // BlocProvider'ı sadece bir kez oluştur
    _groupBloc = sl<GroupBloc>();
  }

  @override
  void dispose() {
    _groupBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!PremiumManager.instance.isPremium) {
      return _buildPremiumRequired(context);
    }

    // Modern grup sistemi için BlocProvider gerekli
    return BlocProvider<GroupBloc>.value(
      value: _groupBloc,
      child: Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.group, color: Colors.indigo),
                  const SizedBox(width: 8),
                  const Text(
                    '👥 Aile Grupları',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // QR Butonları (Premium için)
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      icon: Icons.qr_code_scanner,
                      label: 'Gruba Katıl',
                      color: Colors.blue,
                      onPressed: () => _openGroupJoinPage(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildActionButton(
                      icon: Icons.group_add,
                      label: 'Grup Oluştur',
                      color: Colors.green,
                      onPressed: () => _openGroupCreatePage(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Modern grup listesi widget'ı
              // Expanded yerine ConstrainedBox kullan (Column içinde Expanded çalışmaz)
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 300,
                  minHeight: 100,
                ),
                child: const ModernGroupsListWidget(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumRequired(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.group, color: Colors.grey),
                const SizedBox(width: 8),
                const Text(
                  '👥 Aile Grupları',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                const Icon(Icons.diamond, color: Colors.amber, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            // QR Butonları
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.qr_code_scanner,
                    label: 'Gruba Katıl',
                    color: Colors.blue,
                    onPressed: () => _openGroupJoinPage(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.star,
                    label: 'Premium Ol',
                    color: Colors.amber,
                    onPressed: () => _openPremiumUpgrade(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Column(
                children: [
                  Text(
                    'Aile üyelerinizin güvenliğini takip edin',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Premium ile grup oluşturun ve deprem durumunda aile güvenliğini kontrol edin',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required MaterialColor color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.shade600,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _openGroupJoinPage(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
          child: BlocProvider<GroupBloc>.value(
            value: _groupBloc,
            child: ModernQRScannerWidget(
              onQRScanned: (qrData) {
                Navigator.pop(dialogContext);
                // QR kod işleme logic'i GroupBloc'ta olacak
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('QR kod taranıyor: $qrData'),
                    backgroundColor: Colors.blue,
                  ),
                );
              },
              onError: (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Hata: $error'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              title: 'Gruba Katıl',
              subtitle: 'QR kodu tarayın',
            ),
          ),
        ),
      ),
    );
  }

  void _openGroupCreatePage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider<GroupBloc>.value(
          value: _groupBloc,
          child: const ModernCreateGroupPage(),
        ),
      ),
    );
  }

  void _openPremiumUpgrade(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PremiumUpgradePage()),
    );
  }
}
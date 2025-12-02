import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../../core/security/security_status_page.dart';
import '../../../../shared/widgets/premium_auth_gate.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';
import '../../../sos/presentation/pages/sos_configuration_page.dart';
import '../../../advanced_alert/presentation/pages/advanced_alert_page.dart';
import '../../../group_system/presentation/widgets/modern_groups_list_widget.dart';
import '../../../group_system/presentation/bloc/group_bloc.dart';
import '../../../group_system/group_system_injection.dart';
import '../../../ai_assistant/presentation/pages/ai_assistant_page.dart';

/// Premium özellikler sayfası
/// PROJECT_PLAN.md: Premium UI components
class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  @override
  void initState() {
    super.initState();
    // Sayfa açıldığında premium durumunu yükle (sadece bir kez)
    _loadPremiumStatus();
  }

  Future<void> _loadPremiumStatus() async {
    // loadPremiumStatus() içinde zaten duplicate kontrol var
    await PremiumManager.instance.loadPremiumStatus();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    // Eğer sayfa bottom navigation bar'dan açıldıysa (canPop false), X butonu gösterme
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium'),
        // Sadece push edilmiş sayfa ise X butonu göster
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                },
              )
            : null,
        // Bottom navigation bar'dan açıldıysa otomatik back butonu göster
        automaticallyImplyLeading: canPop,
      ),
      body: StreamBuilder<bool>(
        stream: PremiumManager.instance.statusStream,
        initialData: PremiumManager.instance.isPremium,
        builder: (context, snapshot) {
          final isPremium = snapshot.data ?? false;

          if (isPremium) {
            return _buildPremiumDashboard(context);
          } else {
            return _buildUpgradeScreen(context);
          }
        },
      ),
    );
  }

  Widget _buildPremiumDashboard(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Premium status card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.amber, Colors.orange],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star, color: Colors.white, size: 32),
                SizedBox(height: 8),
                Text(
                  'Premium Aktif',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Tüm özellikler kullanımınızda',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Premium features
          const Text(
            'Premium Özellikleriniz',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          _buildPremiumFeatureCard(
            icon: Icons.location_on,
            title: 'Sınırsız Konum',
            subtitle: 'İstediğiniz kadar konum ekleyin',
            isActive: true,
            onTap: null, // Already integrated in multi-location
          ),

          _buildPremiumFeatureCard(
            icon: Icons.message,
            title: 'WhatsApp Uyarıları',
            subtitle: 'Gelişmiş bildirim sistemi',
            isActive: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PremiumAuthGate(
                  featureName: 'WhatsApp Uyarıları',
                  child: const AdvancedAlertPage(),
                ),
              ),
            ),
          ),

          // SOS WIDGET (Dashboard Style)
          Card(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.red.shade900.withValues(alpha: 0.3)
                : Colors.red.shade50,
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PremiumAuthGate(
                    featureName: 'SOS Acil Yardım',
                    child: const SosConfigurationPage(),
                  ),
                ),
              ),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.sos,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SOS Acil Yardım',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.red.shade300
                                  : Colors.red.shade700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Acil durum bilgilerini düzenle',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.settings,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey.shade500
                          : Colors.grey.shade400,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),

          _buildPremiumFeatureCard(
            icon: Icons.group,
            title: 'Aile Grupları',
            subtitle: 'Güvenlik takip sistemi',
            isActive: true,
            onTap: () => _openGroupsPage(context),
          ),

          _buildPremiumFeatureCard(
            icon: Icons.smart_toy,
            title: 'AI Akıllı Asistan',
            subtitle: 'Risk analizi ve öneriler',
            isActive: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PremiumAuthGate(
                  featureName: 'AI Akıllı Asistan',
                  child: const AIAssistantPage(),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Security status
          Card(
            child: ListTile(
              leading: const Icon(Icons.security, color: Colors.green),
              title: const Text('Güvenlik Durumu'),
              subtitle: const Text('Uygulama güvenlik kontrolleri'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const SecurityStatusPage(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpgradeScreen(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 24),

          // Premium icon
          const Icon(
            Icons.star,
            size: 64,
            color: Colors.amber,
          ),

          const SizedBox(height: 24),

          const Text(
            'Premium\'a Yükselt',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Sınırsız özelliklerle daha güvenli ol',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 32),

          // Features list
          _buildFeatureItem('Sınırsız konum ekleme'),
          _buildFeatureItem('WhatsApp deprem uyarıları'),
          _buildFeatureItem('SOS acil yardım sistemi'),
          _buildFeatureItem('Aile güvenlik takibi'),
          _buildFeatureItem('Gelişmiş harita özellikleri'),
          _buildFeatureItem('Öncelikli müşteri desteği'),

          const SizedBox(height: 32),

          // Upgrade button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () async {
                // Premium upgrade sayfasına git ve geri dönüldüğünde premium durumunu yeniden yükle
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumUpgradePage()),
                );
                // Geri dönüldüğünde premium durumunu yeniden yükle
                if (result == true || mounted) {
                  await _loadPremiumStatus();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
              ),
              child: const Text(
                'Premium Al - 10 TL/ay',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          icon,
          color: isActive ? Colors.green : Colors.grey,
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: isActive
            ? const Icon(Icons.arrow_forward_ios, color: Colors.green)
            : const Icon(Icons.schedule, color: Colors.grey),
        onTap: isActive ? onTap : null,
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  void _openGroupsPage(BuildContext context) {
    // Premium zaten aktifse, authentication kontrolü yapmadan direkt aç
    // Premium aktif olduğu için PremiumAuthGate kullanmıyoruz
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (context) => GroupBloc(
            repository: groupSystemLocator(),
            qrService: groupSystemLocator(),
            safetyService: groupSystemLocator(),
            locationService: groupSystemLocator(),
          ),
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Aile Grupları'),
              backgroundColor: Colors.blue.shade600,
              foregroundColor: Colors.white,
            ),
            body: const ModernGroupsListWidget(),
          ),
        ),
      ),
    );
  }
}

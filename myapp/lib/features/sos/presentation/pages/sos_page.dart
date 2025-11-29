import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/enhanced_sos_service.dart';
import '../../domain/entities/emergency_alert.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';
import '../widgets/sos_consent_dialog.dart';

/// SOS Page - Acil yardım sistemi
/// PROJECT_PLAN.md: Premium Features - SOS & Yardım Sistemi
class SOSPage extends StatefulWidget {
  const SOSPage({super.key});

  @override
  State<SOSPage> createState() => _SOSPageState();
}

class _SOSPageState extends State<SOSPage> {
  bool _isEmergencyActive = false;
  List<EmergencyAlert> _emergencyHistory = [];

  @override
  void initState() {
    super.initState();
    _loadEmergencyHistory();
  }

  Future<void> _loadEmergencyHistory() async {
    final history = await EnhancedSOSService.getSOSHistory();
    if (mounted) {
      setState(() => _emergencyHistory = history);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PremiumManager.instance.isPremium) {
      return _buildPremiumRequired();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS Acil Yardım'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildEmergencyButton(),
            const SizedBox(height: 24),
            _buildQuickActions(),
            const SizedBox(height: 24),
            _buildEmergencyHistory(),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumRequired() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS Acil Yardım'),
        backgroundColor: Colors.red,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Premium Özellik',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'SOS acil yardım sistemi premium üyelik gerektirir',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumUpgradePage()),
                ),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                child: const Text('Premium Üyelik Al'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyButton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red, width: 2),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _isEmergencyActive ? null : _triggerEmergency,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _isEmergencyActive ? Colors.grey : Colors.red,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emergency,
                size: 48,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isEmergencyActive ? 'Acil Durum Aktif' : 'ACİL YARDIM',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Butona basarak acil durum kişilerinize\nkonumunuzu ve durumunuzu bildirin',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hızlı İşlemler',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildQuickActionButton(
                    icon: Icons.contacts,
                    label: 'Acil Kişiler',
                    onTap: () => _showEmergencyContacts(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickActionButton(
                    icon: Icons.medical_services,
                    label: 'Tıbbi Bilgi',
                    onTap: () => _showMedicalInfo(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Colors.red),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyHistory() {
    if (_emergencyHistory.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Henüz acil durum kaydı yok',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Acil Durum Geçmişi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ..._emergencyHistory.take(3).map((alert) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        _getEmergencyIcon(alert.type),
                        size: 20,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getEmergencyTypeText(alert.type),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${alert.timestamp.day}/${alert.timestamp.month}/${alert.timestamp.year}',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _triggerEmergency() async {
    // Önce onay kontrolü
    final prefs = await SharedPreferences.getInstance();
    final hasConsent = prefs.getBool('sos_consent_given') ?? false;
    if (!hasConsent) {
      _showConsentDialog();
      return;
    }

    _showEmergencyTypeDialog();
  }

  void _showConsentDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SOSConsentDialog(
        onAccepted: () => _showEmergencyTypeDialog(),
      ),
    );
  }

  void _showEmergencyTypeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Acil Durum Türü'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEmergencyTypeButton(
                EmergencyType.earthquake, 'Deprem', Icons.waves),
            _buildEmergencyTypeButton(EmergencyType.medical, 'Tıbbi Acil Durum',
                Icons.medical_services),
            _buildEmergencyTypeButton(
                EmergencyType.fire, 'Yangın', Icons.local_fire_department),
            _buildEmergencyTypeButton(
                EmergencyType.accident, 'Kaza', Icons.car_crash),
            _buildEmergencyTypeButton(
                EmergencyType.general, 'Genel Acil Durum', Icons.emergency),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyTypeButton(
      EmergencyType type, String label, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.red),
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        _executeSOSTrigger(type);
      },
    );
  }

  Future<void> _executeSOSTrigger(EmergencyType type) async {
    setState(() => _isEmergencyActive = true);

    try {
      final success = await EnhancedSOSService.triggerEnhancedSOS(
        type: type,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('🚨 SOS aktifleştirildi! Tüm kişiler bilgilendirildi.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
        await _loadEmergencyHistory();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isEmergencyActive = false);
      }
    }
  }

  void _showEmergencyContacts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Acil Durum Kişileri'),
        content: const Text('Acil durum kişileri yönetimi yakında eklenecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  void _showMedicalInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tıbbi Bilgiler'),
        content: const Text('Tıbbi bilgi yönetimi yakında eklenecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  IconData _getEmergencyIcon(EmergencyType type) {
    switch (type) {
      case EmergencyType.earthquake:
        return Icons.waves;
      case EmergencyType.medical:
        return Icons.medical_services;
      case EmergencyType.fire:
        return Icons.local_fire_department;
      case EmergencyType.accident:
        return Icons.car_crash;
      case EmergencyType.general:
        return Icons.emergency;
    }
  }

  String _getEmergencyTypeText(EmergencyType type) {
    switch (type) {
      case EmergencyType.earthquake:
        return 'Deprem Acil Durumu';
      case EmergencyType.medical:
        return 'Tıbbi Acil Durum';
      case EmergencyType.fire:
        return 'Yangın Acil Durumu';
      case EmergencyType.accident:
        return 'Kaza Acil Durumu';
      case EmergencyType.general:
        return 'Genel Acil Durum';
    }
  }
}

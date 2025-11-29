import 'package:flutter/material.dart';
import '../../data/services/ai_assistant_service.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../subscription/presentation/pages/premium_upgrade_page.dart';

/// AI Assistant Page - Akıllı rehber sistemi
/// PROJECT_PLAN.md: Premium Features - Akıllı Asistan
class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({super.key});

  @override
  State<AIAssistantPage> createState() => _AIAssistantPageState();
}

class _AIAssistantPageState extends State<AIAssistantPage> {
  Map<String, dynamic>? _riskAnalysis;
  List<String> _safetyTips = [];
  Map<String, dynamic>? _predictiveWarning;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (PremiumManager.instance.isPremium) {
      _loadAIAnalysis();
    }
  }

  Future<void> _loadAIAnalysis() async {
    setState(() => _isLoading = true);

    try {
      // Simulated user location (İstanbul)
      const latitude = 41.0082;
      const longitude = 28.9784;
      const locationName = 'İstanbul';

      final riskAnalysis = await AIAssistantService.analyzeEarthquakeRisk(
        latitude: latitude,
        longitude: longitude,
        locationName: locationName,
      );

      final safetyTips = await AIAssistantService.getPersonalizedSafetyTips(
        riskLevel: riskAnalysis['riskLevel'],
        locationName: locationName,
        familySize: 3,
      );

      final predictiveWarning = await AIAssistantService.getPredictiveWarning(
        locationName: locationName,
        recentEarthquakes: [
          {'magnitude': 4.2, 'date': '2024-01-15'},
          {'magnitude': 3.8, 'date': '2024-01-10'},
          {'magnitude': 4.5, 'date': '2024-01-05'},
        ],
      );

      if (mounted) {
        setState(() {
          _riskAnalysis = riskAnalysis;
          _safetyTips = safetyTips;
          _predictiveWarning = predictiveWarning;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('AI analizi yüklenemedi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PremiumManager.instance.isPremium) {
      return _buildPremiumRequired();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Akıllı Asistan'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadAIAnalysis,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildRiskAnalysisCard(),
                  const SizedBox(height: 16),
                  _buildSafetyTipsCard(),
                  const SizedBox(height: 16),
                  _buildPredictiveWarningCard(),
                  const SizedBox(height: 16),
                  _buildAIActionsCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildPremiumRequired() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Akıllı Asistan'),
        backgroundColor: Colors.purple,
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
                'AI akıllı asistan premium üyelik gerektirir',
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

  Widget _buildRiskAnalysisCard() {
    if (_riskAnalysis == null) return const SizedBox.shrink();

    final riskLevel = _riskAnalysis!['riskLevel'] as String;
    final riskScore = _riskAnalysis!['riskScore'] as int;
    final locationName = _riskAnalysis!['locationName'] as String;

    Color riskColor;
    switch (riskLevel) {
      case 'Yüksek':
        riskColor = Colors.red;
        break;
      case 'Orta':
        riskColor = Colors.orange;
        break;
      default:
        riskColor = Colors.green;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: Colors.purple),
                const SizedBox(width: 8),
                const Text(
                  'Risk Analizi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locationName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Risk Seviyesi: $riskLevel',
                        style: TextStyle(color: riskColor, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: riskColor.withValues(alpha: 0.1),
                    border: Border.all(color: riskColor, width: 3),
                  ),
                  child: Center(
                    child: Text(
                      '$riskScore',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: riskColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: riskScore / 100,
              backgroundColor: Colors.grey.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation<Color>(riskColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyTipsCard() {
    if (_safetyTips.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb, color: Colors.amber),
                const SizedBox(width: 8),
                const Text(
                  'Kişisel Güvenlik Önerileri',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._safetyTips.take(4).map((tip) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(fontSize: 14),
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

  Widget _buildPredictiveWarningCard() {
    if (_predictiveWarning == null) return const SizedBox.shrink();

    final confidence = _predictiveWarning!['predictionConfidence'] as double;
    final timeframe = _predictiveWarning!['timeframe'] as String;
    final recommendation = _predictiveWarning!['recommendation'] as String;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology, color: Colors.blue),
                const SizedBox(width: 8),
                const Text(
                  'Predictive Uyarı',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Güven Oranı: ${(confidence * 100).toInt()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('Zaman Aralığı: $timeframe'),
                  const SizedBox(height: 8),
                  Text(
                    recommendation,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIActionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.smart_toy, color: Colors.purple),
                const SizedBox(width: 8),
                const Text(
                  'AI İşlemleri',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.analytics,
                    label: 'Yeniden Analiz Et',
                    onTap: _loadAIAnalysis,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.emergency,
                    label: 'Acil Durum Planı',
                    onTap: _showEmergencyPlan,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.purple.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.purple),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmergencyPlan() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AI Acil Durum Planı'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Deprem Öncesi:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• Acil durum çantanızı hazırlayın'),
              Text('• Aile buluşma noktası belirleyin'),
              Text('• Mobilyaları sabitleyin'),
              SizedBox(height: 12),
              Text(
                'Deprem Sırası:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• Çök, kapan, tutun'),
              Text('• Sabit bir yere tutunun'),
              Text('• Başınızı koruyun'),
              SizedBox(height: 12),
              Text(
                'Deprem Sonrası:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• Yaralanmaları kontrol edin'),
              Text('• Gaz, elektrik, su vanalarını kapatın'),
              Text('• Artçı sarsıntılara hazır olun'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}
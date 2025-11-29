import 'package:flutter/material.dart';
import '../../core/premium/premium_manager.dart';
import '../../core/premium/premium_feature_registry.dart';
import '../../core/premium/premium_feature_service.dart';
import '../../features/subscription/presentation/pages/premium_upgrade_page.dart';

/// Premium Feature Gate Widget - Premium özellik kontrolü
/// Merkezi premium feature registry kullanır
/// PROJECT_PLAN.md: Premium Feature Gates
class PremiumFeatureGate extends StatelessWidget {
  final Widget child;
  final String? featureId; // PremiumFeatureIds'den bir ID (opsiyonel)
  final String? featureName; // Opsiyonel: Eğer featureId yoksa kullanılır
  final String? description;
  final bool showUpgradeOverlay;
  
  const PremiumFeatureGate({
    super.key,
    required this.child,
    this.featureId, // Opsiyonel: Eğer verilmezse genel premium kontrolü yapılır
    this.featureName,
    this.description,
    this.showUpgradeOverlay = true,
  });

  @override
  Widget build(BuildContext context) {
    // Feature ID varsa merkezi registry'den kontrol et
    if (featureId != null && PremiumFeatureRegistry.instance.hasFeature(featureId!)) {
      final id = featureId!;
      return StreamBuilder<bool>(
        stream: PremiumFeatureService.instance.featureStream(id),
        initialData: PremiumFeatureService.instance.canAccess(id),
        builder: (context, snapshot) {
          final canAccess = snapshot.data ?? false;
          
          if (canAccess) {
            return child;
          }
          
          return _buildUpgradeUI(context);
        },
      );
    }
    
    // Feature ID yoksa genel premium kontrolü (geriye dönük uyumluluk)
    return StreamBuilder<bool>(
      stream: PremiumManager.instance.statusStream,
      initialData: PremiumManager.instance.isPremium,
      builder: (context, snapshot) {
        final isPremium = snapshot.data ?? false;
        
        if (isPremium) {
          return child;
        }
        
        return _buildUpgradeUI(context);
      },
    );
  }

  Widget _buildUpgradeUI(BuildContext context) {
    if (showUpgradeOverlay) {
      return Stack(
        children: [
          Opacity(
            opacity: 0.3,
            child: child,
          ),
          Positioned.fill(
            child: _buildUpgradeOverlay(context),
          ),
        ],
      );
    }
    
    return _buildUpgradeCard(context);
  }

  String _getFeatureName() {
    if (featureId != null) {
      final feature = PremiumFeatureRegistry.instance.getFeature(featureId!);
      if (feature != null) {
        return feature.name;
      }
    }
    return featureName ?? 'Premium Özellik';
  }

  String _getDescription() {
    if (featureId != null) {
      final feature = PremiumFeatureRegistry.instance.getFeature(featureId!);
      if (feature != null) {
        return feature.description;
      }
    }
    return description ?? 'Bu özellik premium üyelik gerektirir.';
  }
  
  Widget _buildUpgradeOverlay(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.diamond,
              size: 48,
              color: Colors.amber,
            ),
            const SizedBox(height: 12),
            Text(
              'Premium Özellik',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _getFeatureName(),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              _getDescription(),
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _navigateToUpgrade(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Premium Ol'),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildUpgradeCard(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.diamond,
              size: 48,
              color: Colors.amber,
            ),
            const SizedBox(height: 16),
            Text(
              'Premium Özellik: ${_getFeatureName()}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _getDescription(),
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _navigateToUpgrade(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Premium Üyeliği Başlat',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  void _navigateToUpgrade(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PremiumUpgradePage(),
      ),
    );
  }
}

/// Premium Feature Button - Premium özellik butonu
class PremiumFeatureButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onPressed;
  final String featureName;
  
  const PremiumFeatureButton({
    super.key,
    required this.text,
    required this.icon,
    this.onPressed,
    required this.featureName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: PremiumManager.instance.statusStream,
      initialData: PremiumManager.instance.isPremium,
      builder: (context, snapshot) {
        final isPremium = snapshot.data ?? false;
        
        return ElevatedButton.icon(
          onPressed: isPremium ? onPressed : () => _showUpgradeDialog(context),
          icon: Icon(icon),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text),
              if (!isPremium) ...[
                const SizedBox(width: 4),
                const Icon(Icons.diamond, size: 16, color: Colors.amber),
              ],
            ],
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: isPremium ? null : Colors.grey[300],
            foregroundColor: isPremium ? null : Colors.grey[600],
          ),
        );
      },
    );
  }
  
  void _showUpgradeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.diamond, color: Colors.amber),
            SizedBox(width: 8),
            Text('Premium Özellik'),
          ],
        ),
        content: Text('$featureName premium üyelik gerektirir.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const PremiumUpgradePage(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.white,
            ),
            child: const Text('Premium Ol'),
          ),
        ],
      ),
    );
  }
}
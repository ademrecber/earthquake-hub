import 'package:flutter/material.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../data/entities/subscription_entity.dart';
import '../widgets/premium_header_widget.dart';
import '../widgets/premium_features_list.dart';
import '../widgets/premium_pricing_cards.dart';
import '../widgets/premium_subscription_info.dart';
import '../services/premium_purchase_service.dart';

/// Premium Upgrade Page - Modüler ve optimize
class PremiumUpgradePage extends StatefulWidget {
  const PremiumUpgradePage({super.key});

  @override
  State<PremiumUpgradePage> createState() => _PremiumUpgradePageState();
}

class _PremiumUpgradePageState extends State<PremiumUpgradePage> {
  final PremiumPurchaseService _purchaseService = PremiumPurchaseService();
  bool _isLoading = false;
  SubscriptionType _selectedType = SubscriptionType.monthly;
  bool _isPremium = false;

  @override
  void initState() {
    super.initState();
    _checkPremiumStatus();
  }

  Future<void> _checkPremiumStatus() async {
    await PremiumManager.instance.loadPremiumStatus();
    if (mounted) {
      setState(() {
        _isPremium = PremiumManager.instance.isPremium;
      });
    }
  }

  Future<void> _handleUpgrade() async {
    setState(() => _isLoading = true);

    try {
      final result = await _purchaseService.purchasePremium(_selectedType);

      if (!mounted) return;

      if (result.isSuccess) {
        await _checkPremiumStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true);
        }
      } else if (result == PurchaseResult.alreadyPremium) {
        await _checkPremiumStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else if (result == PurchaseResult.productsNotLoaded) {
        _showProductsNotLoadedDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showProductsNotLoadedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 8),
            Text('Premium Ürünler Yüklenemedi'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Google Play Console\'da ürünler tanımlı olmalı ve uygulama yayınlanmış olmalı.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text('Yapılması gerekenler:'),
              SizedBox(height: 8),
              Text('1. Google Play Console\'a giriş yapın'),
              Text('2. Uygulamanızı oluşturun (en az Internal Testing)'),
              Text('3. Monetization → Products → Subscriptions'),
              Text('4. Şu ürün ID\'lerini ekleyin:'),
              SizedBox(height: 8),
              Text('   • premium_monthly (Aylık)'),
              Text('   • premium_yearly (Yıllık)'),
              SizedBox(height: 8),
              Text('5. Uygulamayı Internal Testing\'e yükleyin'),
              Text('6. Test hesabınızı ekleyin'),
              SizedBox(height: 16),
              Text(
                'Not: Emülatörde test edemezsiniz. Gerçek cihazda Google Play Store üzerinden test edin.',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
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

  Future<void> _handleRestorePurchase() async {
    setState(() => _isLoading = true);

    try {
      final restored = await _purchaseService.restorePurchases();

      if (!mounted) return;

      if (restored) {
        await _checkPremiumStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Premium üyeliğiniz geri yüklendi!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Geri yüklenecek premium üyelik bulunamadı.'),
            backgroundColor: Colors.orange,
          ),
        );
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
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Premium Üyelik'),
        backgroundColor: Colors.amber,
      ),
      body: _isPremium ? _buildPremiumActiveContent() : _buildPremiumContent(),
    );
  }

  Widget _buildPremiumActiveContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          PremiumHeaderWidget(isActive: true),
          const SizedBox(height: 24),
          const PremiumFeaturesList(),
          const SizedBox(height: 24),
          const PremiumSubscriptionInfo(),
        ],
      ),
    );
  }

  Widget _buildPremiumContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          PremiumHeaderWidget(isActive: false),
          const SizedBox(height: 24),
          const PremiumFeaturesList(),
          const SizedBox(height: 24),
          PremiumPricingCards(
            selectedType: _selectedType,
            onTypeChanged: (type) => setState(() => _selectedType = type),
          ),
          const SizedBox(height: 32),
          _buildUpgradeButton(),
          const SizedBox(height: 16),
          _buildRestorePurchaseButton(),
        ],
      ),
    );
  }

  Widget _buildUpgradeButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleUpgrade,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amber,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Premium Üyeliği Başlat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildRestorePurchaseButton() {
    return TextButton(
      onPressed: _isLoading ? null : _handleRestorePurchase,
      child: const Text(
        'Hesabım Var - Satın Alımları Geri Yükle',
        style: TextStyle(
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

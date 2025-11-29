import 'package:flutter/material.dart';
import '../../data/entities/subscription_entity.dart';

/// Premium fiyatlandırma kartları widget'ı
class PremiumPricingCards extends StatelessWidget {
  final SubscriptionType selectedType;
  final Function(SubscriptionType) onTypeChanged;

  const PremiumPricingCards({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildPricingCard(
          type: SubscriptionType.monthly,
          title: 'Aylık',
          price: '10 TL',
          period: '/ay',
          isPopular: false,
        ),
        const SizedBox(height: 12),
        _buildPricingCard(
          type: SubscriptionType.yearly,
          title: 'Yıllık',
          price: '100 TL',
          period: '/yıl',
          isPopular: true,
          discount: '2 ay ücretsiz!',
        ),
      ],
    );
  }

  Widget _buildPricingCard({
    required SubscriptionType type,
    required String title,
    required String price,
    required String period,
    required bool isPopular,
    String? discount,
  }) {
    final isSelected = selectedType == type;

    return GestureDetector(
      onTap: () => onTypeChanged(type),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? Colors.amber
                : Colors.grey.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? Colors.amber.withValues(alpha: 0.1) : null,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: Colors.amber,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isPopular) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Popüler',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (discount != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      discount,
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              '$price$period',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


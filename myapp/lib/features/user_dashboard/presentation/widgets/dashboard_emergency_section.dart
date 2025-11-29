import 'package:flutter/material.dart';
import '../../../emergency_guide/presentation/widgets/emergency_guide_card.dart';
import '../../../emergency_guide/domain/entities/emergency_guide_entity.dart';

/// Dashboard acil durum rehberi bölümü
class DashboardEmergencySection extends StatelessWidget {
  final List<EmergencyGuideEntity> emergencyGuides;

  const DashboardEmergencySection({
    super.key,
    required this.emergencyGuides,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.emergency, color: Colors.red),
              const SizedBox(width: 8),
              Text(
                '🚨 Acil Durum Rehberi',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: emergencyGuides.length,
            itemBuilder: (context, index) {
              return Container(
                width: 200,
                margin: const EdgeInsets.only(right: 12),
                child: EmergencyGuideCard(guide: emergencyGuides[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}


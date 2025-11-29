import 'package:flutter/material.dart';
import '../../domain/entities/emergency_guide_entity.dart';

class EmergencyGuideDetailPage extends StatelessWidget {
  final EmergencyGuideEntity guide;

  const EmergencyGuideDetailPage({
    super.key,
    required this.guide,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(guide.title),
        backgroundColor: _getCategoryColor(guide.category),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Card(
              color: _getCategoryColor(guide.category).withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Text(
                      guide.icon,
                      style: const TextStyle(fontSize: 48),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            guide.title,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            guide.description,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _getCategoryColor(guide.category),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _getCategoryText(guide.category),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Steps Section
            Text(
              '📋 Adım Adım Rehber',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Steps List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: guide.steps.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _getCategoryColor(guide.category),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      guide.steps[index],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Icon(
                      Icons.check_circle_outline,
                      color: _getCategoryColor(guide.category),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Emergency Numbers Card
            if (guide.category == 'during' || guide.category == 'after') ...[
              Card(
                color: Colors.red.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.phone, color: Colors.red),
                          const SizedBox(width: 8),
                          Text(
                            '🚨 Acil Durum Numaraları',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildEmergencyNumber('112', 'Acil Çağrı Merkezi'),
                      _buildEmergencyNumber('110', 'İtfaiye'),
                      _buildEmergencyNumber('155', 'Polis'),
                      _buildEmergencyNumber('156', 'Jandarma'),
                      _buildEmergencyNumber('122', 'Sahil Güvenlik'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Important Note
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        '⚠️ Önemli Hatırlatma',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Bu rehber genel bilgilendirme amaçlıdır. Acil durumlarda profesyonel yardım alın. Düzenli olarak deprem tatbikatlarına katılın ve ailenizle acil durum planınızı gözden geçirin.',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyNumber(String number, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(description),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'during': return Colors.red;
      case 'after': return Colors.orange;
      case 'before': return Colors.blue;
      case 'preparation': return Colors.green;
      default: return Colors.grey;
    }
  }

  String _getCategoryText(String category) {
    switch (category) {
      case 'during': return 'DEPREM SIRASI';
      case 'after': return 'DEPREM SONRASI';
      case 'before': return 'HAZIRLIK';
      case 'preparation': return 'MALZEMELER';
      default: return 'GENEL';
    }
  }
}
import 'package:flutter/material.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import '../../data/services/earthquake_details_service.dart';
import '../widgets/earthquake_details_card.dart';

class EarthquakeDetailsPage extends StatelessWidget {
  final EarthquakeEntity earthquake;

  const EarthquakeDetailsPage({
    super.key,
    required this.earthquake,
  });

  @override
  Widget build(BuildContext context) {
    final details = EarthquakeDetailsService.generateDetails(earthquake);

    return Scaffold(
      appBar: AppBar(
        title: Text('Deprem Detayları'),
        backgroundColor: _getMagnitudeColor(earthquake.magnitude),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Ana Deprem Bilgisi
            Card(
              margin: const EdgeInsets.all(8),
              color: _getMagnitudeColor(earthquake.magnitude).withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: _getMagnitudeColor(earthquake.magnitude),
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Büyüklük ${earthquake.magnitude.toStringAsFixed(1)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: _getMagnitudeColor(
                                          earthquake.magnitude),
                                    ),
                              ),
                              Text(
                                earthquake.location,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                _formatDateTime(earthquake.dateTime),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Detaylı Bilgiler
            EarthquakeDetailsCard(details: details),

            // Artçı Sarsıntılar
            if (details.aftershocks.isNotEmpty)
              Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.timeline, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            'Beklenen Artçı Sarsıntılar',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...details.aftershocks.take(3).map(
                            (aftershock) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Büyüklük ${aftershock.magnitude.toStringAsFixed(1)} - %${aftershock.probability.toInt()} olasılık',
                                    ),
                                  ),
                                  Text(
                                    _formatDateTime(aftershock.dateTime),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: Colors.grey[600],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),

            // Geçmiş Analizi
            if (details.history != null)
              Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.history, color: Colors.purple),
                          const SizedBox(width: 8),
                          Text(
                            'Bölge Deprem Geçmişi',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                          'Son 6 ayda ${details.history!.totalCount} deprem kaydedildi'),
                      Text(
                          'Ortalama büyüklük: ${details.history!.averageMagnitude.toStringAsFixed(1)}'),
                      if (details.history!.lastMajorEarthquake != null)
                        Text(
                            'Son büyük deprem: ${_formatDateTime(details.history!.lastMajorEarthquake!)}'),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _getMagnitudeColor(double magnitude) {
    if (magnitude >= 6.0) return Colors.red;
    if (magnitude >= 5.0) return Colors.deepOrange;
    if (magnitude >= 4.0) return Colors.orange;
    return Colors.amber;
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}.${dateTime.month}.${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

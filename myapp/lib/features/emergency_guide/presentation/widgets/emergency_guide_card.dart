import 'package:flutter/material.dart';
import '../../domain/entities/emergency_guide_entity.dart';
import '../pages/emergency_guide_detail_page.dart';

class EmergencyGuideCard extends StatelessWidget {
  final EmergencyGuideEntity guide;

  const EmergencyGuideCard({
    super.key,
    required this.guide,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EmergencyGuideDetailPage(guide: guide),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Row(
                  children: [
                    Text(
                      guide.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            guide.title,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            guide.description,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                              fontSize: 11,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getCategoryColor(guide.category),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getCategoryText(guide.category),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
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
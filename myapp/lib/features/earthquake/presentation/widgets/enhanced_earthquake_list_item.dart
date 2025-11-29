import 'package:flutter/material.dart';
import '../../domain/entities/earthquake_entity.dart';
import '../../../../core/utils/app_localizations.dart';

class EnhancedEarthquakeListItem extends StatelessWidget {
  final EarthquakeEntity earthquake;
  final bool showSource;

  const EnhancedEarthquakeListItem({
    super.key,
    required this.earthquake,
    this.showSource = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getMagnitudeColor(earthquake.magnitude),
          child: Text(
            earthquake.magnitude.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(
          earthquake.location,
          style: const TextStyle(fontWeight: FontWeight.w500),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  _formatTimeAgo(earthquake.dateTime, context),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                if (showSource) ...[
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _getSourceColor(earthquake.source),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      earthquake.source,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  '${earthquake.latitude.toStringAsFixed(2)}, ${earthquake.longitude.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 11),
                ),
                if (earthquake.depth > 0) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.vertical_align_bottom, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '${earthquake.depth.toStringAsFixed(0)} km',
                    style: TextStyle(color: Colors.grey[600], fontSize: 11),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getMagnitudeColor(earthquake.magnitude),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'M${earthquake.magnitude.toStringAsFixed(1)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _getIntensityText(earthquake.magnitude, context),
              style: const TextStyle(fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        onTap: () => _showEarthquakeDetails(context, earthquake),
      ),
    );
  }

  Color _getMagnitudeColor(double magnitude) {
    if (magnitude >= 7.0) return Colors.red;
    if (magnitude >= 6.0) return Colors.deepOrange;
    if (magnitude >= 5.0) return Colors.orange;
    if (magnitude >= 4.0) return Colors.amber;
    if (magnitude >= 3.0) return Colors.green;
    return Colors.blue;
  }

  Color _getSourceColor(String source) {
    switch (source.toUpperCase()) {
      case 'AFAD':
        return Colors.red;
      case 'USGS':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _getIntensityText(double magnitude, BuildContext context) {
    final localizations = AppLocalizations.of(context);
    if (magnitude >= 7.0) return AppLocalizations.translate('major', localizations.languageCode);
    if (magnitude >= 6.0) return AppLocalizations.translate('strong', localizations.languageCode);
    if (magnitude >= 5.0) return AppLocalizations.translate('moderate', localizations.languageCode);
    if (magnitude >= 4.0) return AppLocalizations.translate('light', localizations.languageCode);
    return AppLocalizations.translate('minor', localizations.languageCode);
  }

  String _formatTimeAgo(DateTime dateTime, BuildContext context) {
    // UTC saat dönüşümü - saat dilimi farkını düzelt
    final now = DateTime.now().toUtc();
    final earthquakeTime = dateTime.toUtc();
    final difference = now.difference(earthquakeTime);
    final localizations = AppLocalizations.of(context);

    if (difference.inMinutes < 1) {
      return AppLocalizations.translate('just_now', localizations.languageCode);
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} ${AppLocalizations.translate('minutes_ago', localizations.languageCode)}';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ${AppLocalizations.translate('hours_ago', localizations.languageCode)}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ${AppLocalizations.translate('days_ago', localizations.languageCode)}';
    } else {
      return '${dateTime.day}.${dateTime.month}.${dateTime.year}';
    }
  }

  void _showEarthquakeDetails(BuildContext context, EarthquakeEntity earthquake) {
    final localizations = AppLocalizations.of(context);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getMagnitudeColor(earthquake.magnitude),
                  child: Text(
                    'M${earthquake.magnitude.toStringAsFixed(1)}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    earthquake.location,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildDetailRow(context, AppLocalizations.translate('magnitude', localizations.languageCode), 'M${earthquake.magnitude.toStringAsFixed(1)} (${_getIntensityText(earthquake.magnitude, context)})'),
            _buildDetailRow(context, AppLocalizations.translate('date_time', localizations.languageCode), '${earthquake.dateTime.day}.${earthquake.dateTime.month}.${earthquake.dateTime.year} ${earthquake.dateTime.hour.toString().padLeft(2, '0')}:${earthquake.dateTime.minute.toString().padLeft(2, '0')}'),
            _buildDetailRow(context, AppLocalizations.translate('coordinates', localizations.languageCode), '${earthquake.latitude.toStringAsFixed(4)}, ${earthquake.longitude.toStringAsFixed(4)}'),
            if (earthquake.depth > 0)
              _buildDetailRow(context, AppLocalizations.translate('depth', localizations.languageCode), '${earthquake.depth.toStringAsFixed(1)} km'),
            _buildDetailRow(context, AppLocalizations.translate('source', localizations.languageCode), earthquake.source),
            _buildDetailRow(context, AppLocalizations.translate('time', localizations.languageCode), _formatTimeAgo(earthquake.dateTime, context)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.translate('close', localizations.languageCode)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
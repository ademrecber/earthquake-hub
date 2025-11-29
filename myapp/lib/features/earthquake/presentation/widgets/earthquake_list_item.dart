import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/earthquake_entity.dart';
import '../../../../core/utils/time_utils.dart';

class EarthquakeListItem extends StatefulWidget {
  final EarthquakeEntity earthquake;

  const EarthquakeListItem({
    super.key,
    required this.earthquake,
  });

  @override
  State<EarthquakeListItem> createState() => _EarthquakeListItemState();
}

class _EarthquakeListItemState extends State<EarthquakeListItem> {
  String? _distanceText;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  Future<void> _calculateDistance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userLat = prefs.getDouble('user_latitude');
      final userLng = prefs.getDouble('user_longitude');
      
      if (userLat != null && userLng != null) {
        final distance = Geolocator.distanceBetween(
          userLat, userLng,
          widget.earthquake.latitude, widget.earthquake.longitude,
        ) / 1000; // Convert to km
        
        if (mounted) {
          setState(() {
            _distanceText = '${distance.toStringAsFixed(0)} km';
          });
        }
      }
    } catch (e) {
      // Ignore distance calculation errors
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRecent = TimeUtils.isRecent(widget.earthquake.dateTime, hoursThreshold: 1);
    final isVeryRecent = TimeUtils.isVeryRecent(widget.earthquake.dateTime);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: isVeryRecent ? Colors.red.withValues(alpha: 0.05) : null,
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundColor: _getMagnitudeColor(widget.earthquake.magnitude),
              child: Text(
                widget.earthquake.magnitude.toStringAsFixed(1),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (isVeryRecent)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                widget.earthquake.location,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            _buildSourceChip(widget.earthquake.source),
            const SizedBox(width: 8),
            if (isRecent)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isVeryRecent ? Colors.red : Colors.orange,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isVeryRecent ? 'ŞİMDİ' : 'YENİ',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getTimeAgo(widget.earthquake.dateTime),
              style: TextStyle(
                color: isRecent ? Colors.red : Colors.grey[600],
                fontWeight: isRecent ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
            Row(
              children: [
                Icon(Icons.layers, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  '${widget.earthquake.depth.toStringAsFixed(1)} km derinlik',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
                if (_distanceText != null) ...[
                  Text(' • ', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                  Icon(Icons.location_on, size: 12, color: Colors.blue),
                  Text(
                    ' $_distanceText uzaklık',
                    style: TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Icon(
          _getMagnitudeIcon(widget.earthquake.magnitude),
          color: _getMagnitudeColor(widget.earthquake.magnitude),
        ),
        onTap: () {
          _showEarthquakeDetails(context);
        },
      ),
    );
  }

  Widget _buildSourceChip(String source) {
    Color chipColor;
    String displayText;
    
    if (source.toUpperCase().contains('AFAD')) {
      chipColor = Colors.red;
      displayText = 'AFAD';
    } else if (source.toUpperCase().contains('USGS')) {
      chipColor = Colors.blue;
      displayText = 'USGS';
    } else if (source.toUpperCase().contains('EMSC')) {
      chipColor = Colors.green;
      displayText = 'EMSC';
    } else {
      chipColor = Colors.grey;
      displayText = 'OTHER';
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: chipColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        displayText,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: chipColor,
        ),
      ),
    );
  }

  Color _getMagnitudeColor(double magnitude) {
    if (magnitude >= 7.0) return Colors.red[700]!;
    if (magnitude >= 6.0) return Colors.red[500]!;
    if (magnitude >= 5.0) return Colors.orange[600]!;
    if (magnitude >= 4.0) return Colors.yellow[700]!;
    return Colors.green[600]!;
  }

  IconData _getMagnitudeIcon(double magnitude) {
    if (magnitude >= 6.0) return Icons.warning;
    if (magnitude >= 5.0) return Icons.priority_high;
    if (magnitude >= 4.0) return Icons.info;
    return Icons.circle;
  }

  void _showEarthquakeDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Deprem Detayları'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Büyüklük', '${widget.earthquake.magnitude}'),
            _buildDetailRow('Konum', widget.earthquake.location),
            _buildDetailRow('Tarih', DateFormat('dd.MM.yyyy HH:mm:ss').format(widget.earthquake.dateTime)),
            _buildDetailRow('Derinlik', '${widget.earthquake.depth} km'),
            if (_distanceText != null) _buildDetailRow('Uzaklık', _distanceText!),
            _buildDetailRow('Enlem', '${widget.earthquake.latitude}'),
            _buildDetailRow('Boylam', '${widget.earthquake.longitude}'),
            _buildDetailRow('Kaynak', widget.earthquake.source),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    return TimeUtils.getTimeAgo(dateTime);
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
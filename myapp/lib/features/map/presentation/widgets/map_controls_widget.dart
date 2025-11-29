import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapControlsWidget extends StatelessWidget {
  final bool showDistanceCircles;
  final bool showEarthquakeHistory;
  final MapType currentMapType;
  final VoidCallback onDistanceCirclesToggle;
  final VoidCallback onEarthquakeHistoryToggle;
  final Function(MapType) onMapTypeChanged;
  final VoidCallback onFilterPressed;

  const MapControlsWidget({
    super.key,
    required this.showDistanceCircles,
    required this.showEarthquakeHistory,
    required this.currentMapType,
    required this.onDistanceCirclesToggle,
    required this.onEarthquakeHistoryToggle,
    required this.onMapTypeChanged,
    required this.onFilterPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(showDistanceCircles ? Icons.radio_button_checked : Icons.radio_button_unchecked),
          onPressed: onDistanceCirclesToggle,
          tooltip: 'Mesafe Çemberleri',
        ),
        IconButton(
          icon: Icon(
            showEarthquakeHistory ? Icons.timeline : Icons.timeline_outlined,
            color: showEarthquakeHistory ? Colors.red : null,
          ),
          onPressed: onEarthquakeHistoryToggle,
          tooltip: 'Deprem Geçmişi',
        ),
        PopupMenuButton<MapType>(
          icon: Icon(
            currentMapType == MapType.satellite ? Icons.satellite_alt : Icons.map,
            color: currentMapType == MapType.satellite ? Colors.blue : Colors.grey,
          ),
          onSelected: onMapTypeChanged,
          itemBuilder: (context) => [
            _buildMapTypeItem(MapType.satellite, '🛰️ Uydu', Icons.satellite_alt),
            _buildMapTypeItem(MapType.normal, '🗺️ Normal', Icons.map),
            _buildMapTypeItem(MapType.terrain, '🏔️ Arazi', Icons.terrain),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.filter_list),
          onPressed: onFilterPressed,
        ),
      ],
    );
  }

  PopupMenuItem<MapType> _buildMapTypeItem(MapType type, String label, IconData icon) {
    return PopupMenuItem(
      value: type,
      child: Row(
        children: [
          Icon(icon, color: type == MapType.satellite ? Colors.blue : null),
          const SizedBox(width: 8),
          Text(label),
          if (currentMapType == type) ...[
            const Spacer(),
            const Icon(Icons.check, color: Colors.green),
          ],
        ],
      ),
    );
  }
}
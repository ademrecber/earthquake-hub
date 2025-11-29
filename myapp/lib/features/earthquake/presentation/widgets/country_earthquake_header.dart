import 'package:flutter/material.dart';
import '../../../earthquake_filter/domain/entities/earthquake_filter_entity.dart';
import 'earthquake_info_panel.dart';
import 'magnitude_filter_widget.dart';

class CountryEarthquakeHeader extends StatelessWidget {
  final EarthquakeFilterEntity? currentFilter;
  final DateTime? lastRefresh;
  final double minMagnitude;
  final ValueChanged<double> onMagnitudeChanged;

  const CountryEarthquakeHeader({
    super.key,
    required this.currentFilter,
    required this.lastRefresh,
    required this.minMagnitude,
    required this.onMagnitudeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (currentFilter != null)
          EarthquakeInfoPanel(
            currentFilter: currentFilter!,
            lastRefresh: lastRefresh,
          ),
        MagnitudeFilterWidget(
          minMagnitude: minMagnitude,
          onMagnitudeChanged: onMagnitudeChanged,
        ),
        const Divider(height: 1),
      ],
    );
  }
}

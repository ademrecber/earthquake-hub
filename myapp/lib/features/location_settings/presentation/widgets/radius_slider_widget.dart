import 'package:flutter/material.dart';

class RadiusSliderWidget extends StatelessWidget {
  final double currentRadius;
  final Function(double) onChanged;

  const RadiusSliderWidget({
    super.key,
    required this.currentRadius,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notification Radius: ${currentRadius.toInt()} km',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Slider(
          value: currentRadius,
          min: 5.0,
          max: 500.0,
          divisions: 99,
          label: '${currentRadius.toInt()} km',
          onChanged: onChanged,
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('5 km'),
            Text('500 km'),
          ],
        ),
      ],
    );
  }
}
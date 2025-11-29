import 'package:flutter/material.dart';

class MagnitudeSliderWidget extends StatelessWidget {
  final double currentMagnitude;
  final Function(double) onChanged;

  const MagnitudeSliderWidget({
    super.key,
    required this.currentMagnitude,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Minimum Magnitude: ${currentMagnitude.toStringAsFixed(1)}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Slider(
          value: currentMagnitude,
          min: 1.0,
          max: 9.0,
          divisions: 80,
          label: currentMagnitude.toStringAsFixed(1),
          onChanged: onChanged,
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('1.0'),
            Text('9.0'),
          ],
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';

class LocationInputWidget extends StatelessWidget {
  final dynamic settings;

  const LocationInputWidget({super.key, required this.settings});

  void _openLocationPicker(BuildContext context) {
    Navigator.pushNamed(context, '/add-location');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (settings.hasLocation)
          ListTile(
            leading: const Icon(Icons.location_on),
            title: Text(settings.city ?? 'Unknown Location'),
            subtitle: Text('${settings.latitude?.toStringAsFixed(4)}, ${settings.longitude?.toStringAsFixed(4)}'),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _openLocationPicker(context),
            ),
          )
        else
          ListTile(
            leading: const Icon(Icons.location_off),
            title: const Text('No location set'),
            subtitle: const Text('Tap to set your location'),
            onTap: () => _openLocationPicker(context),
          ),
      ],
    );
  }
}
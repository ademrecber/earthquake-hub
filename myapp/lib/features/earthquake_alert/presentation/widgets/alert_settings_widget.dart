import 'package:flutter/material.dart';

import '../../domain/entities/alert_criteria.dart';

class AlertSettingsWidget extends StatefulWidget {
  final AlertCriteria criteria;
  final Function(AlertCriteria) onCriteriaChanged;

  const AlertSettingsWidget({
    super.key,
    required this.criteria,
    required this.onCriteriaChanged,
  });

  @override
  State<AlertSettingsWidget> createState() => _AlertSettingsWidgetState();
}

class _AlertSettingsWidgetState extends State<AlertSettingsWidget> {
  late AlertCriteria _criteria;

  @override
  void initState() {
    super.initState();
    _criteria = widget.criteria;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deprem Uyarı Ayarları',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            
            // Magnitude threshold
            Text('Minimum Büyüklük: ${_criteria.minMagnitude.toStringAsFixed(1)}'),
            Slider(
              value: _criteria.minMagnitude,
              min: 3.0,
              max: 7.0,
              divisions: 40,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(minMagnitude: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
            
            // Distance threshold
            Text('Maksimum Mesafe: ${_criteria.maxDistanceKm.toInt()} km'),
            Slider(
              value: _criteria.maxDistanceKm,
              min: 5,
              max: 200,
              divisions: 39,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(maxDistanceKm: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
            
            const Divider(),
            
            // Alert types
            SwitchListTile(
              title: const Text('🔊 Ses Uyarısı'),
              value: _criteria.soundEnabled,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(soundEnabled: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
            
            SwitchListTile(
              title: const Text('📳 Titreşim'),
              value: _criteria.vibrationEnabled,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(vibrationEnabled: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
            
            SwitchListTile(
              title: const Text('🔔 Bildirim'),
              value: _criteria.pushNotificationEnabled,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(pushNotificationEnabled: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
            
            const Divider(),
            
            // Active status
            SwitchListTile(
              title: const Text('✅ Uyarılar Aktif'),
              subtitle: const Text('24/7 deprem uyarı sistemi'),
              value: _criteria.isActive,
              onChanged: (value) {
                setState(() {
                  _criteria = _criteria.copyWith(isActive: value);
                });
                widget.onCriteriaChanged(_criteria);
              },
            ),
          ],
        ),
      ),
    );
  }


}
import 'package:flutter/material.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../domain/entities/saved_location.dart';

class LocationFormFields extends StatelessWidget {
  final TextEditingController nameController;
  final LocationType selectedType;
  final ValueChanged<LocationType> onTypeChanged;

  const LocationFormFields({
    super.key,
    required this.nameController,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.translate('location_details', 'tr'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.translate('location_name', 'tr'),
                hintText: AppLocalizations.translate('enter_location_name', 'tr'),
                prefixIcon: const Icon(Icons.label),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return AppLocalizations.translate('location_name_required', 'tr');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<LocationType>(
              initialValue: selectedType,
              decoration: InputDecoration(
                labelText: AppLocalizations.translate('location_type', 'tr'),
                prefixIcon: Icon(_getTypeIcon(selectedType)),
                border: const OutlineInputBorder(),
              ),
              items: LocationType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Row(
                    children: [
                      Icon(
                        _getTypeIcon(type),
                        color: _getTypeColor(type),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(type.displayName),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  onTypeChanged(value);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _getTypeIcon(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Icons.home;
      case LocationType.work:
        return Icons.work;
      case LocationType.family:
        return Icons.family_restroom;
      case LocationType.custom:
        return Icons.place;
    }
  }

  Color _getTypeColor(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Colors.blue;
      case LocationType.work:
        return Colors.orange;
      case LocationType.family:
        return Colors.green;
      case LocationType.custom:
        return Colors.purple;
    }
  }
}
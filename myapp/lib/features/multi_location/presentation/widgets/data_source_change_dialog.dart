import 'package:flutter/material.dart';

/// Dialog for data source change when adding a location that requires different source
class DataSourceChangeDialog extends StatelessWidget {
  final String currentSource;
  final String requiredSource;
  final String locationName;

  const DataSourceChangeDialog({
    super.key,
    required this.currentSource,
    required this.requiredSource,
    required this.locationName,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String currentSource,
    required String requiredSource,
    required String locationName,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => DataSourceChangeDialog(
        currentSource: currentSource,
        requiredSource: requiredSource,
        locationName: locationName,
      ),
    );
  }

  String _getSourceName(String source) {
    switch (source) {
      case 'AFAD':
        return 'AFAD (Türkiye)';
      case 'USGS':
        return 'USGS (Global)';
      case 'EMSC':
        return 'EMSC (Avrupa)';
      default:
        return source;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Veri Kaynağı Değişikliği'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$locationName konumu için ${_getSourceName(requiredSource)} veri kaynağı gerekli.',
          ),
          const SizedBox(height: 8),
          Text(
            'Tüm konumlarınız için ${_getSourceName(requiredSource)} kullanılsın mı?',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Not: Mevcut kaynak: ${_getSourceName(currentSource)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Onayla'),
        ),
      ],
    );
  }
}


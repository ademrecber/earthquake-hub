import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../earthquake/data/models/earthquake_model.dart';
import '../../../earthquake/domain/entities/earthquake_entity.dart';
import 'earthquake_history_service.dart';

class FirestoreHistorySyncService {
  FirestoreHistorySyncService._();

  static final FirestoreHistorySyncService instance =
      FirestoreHistorySyncService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> syncLatest({int limit = 50}) async {
    try {
      final snapshot = await _firestore
          .collection('earthquakes')
          .orderBy('occurredAt', descending: true)
          .limit(limit)
          .get();

      final earthquakes = snapshot.docs
          .map(
            (doc) => _mapToEntity(doc.data()),
          )
          .whereType<EarthquakeEntity>()
          .toList();

      if (earthquakes.isNotEmpty) {
        await EarthquakeHistoryService.instance.saveEarthquakesToHistory(
          earthquakes,
        );
      }
    } catch (_) {}
  }

  EarthquakeEntity? _mapToEntity(Map<String, dynamic> data) {
    try {
      return EarthquakeModel(
        id: data['eventId']?.toString() ?? data['id']?.toString() ?? '',
        magnitude: (data['magnitude'] as num?)?.toDouble() ?? 0.0,
        location: data['location']?.toString() ?? '',
        dateTime: _parseTimestamp(data['occurredAt']),
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
        depth: (data['depth'] as num?)?.toDouble() ?? 0.0,
        source: data['source']?.toString() ?? 'AFAD',
      );
    } catch (_) {
      return null;
    }
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }

    return DateTime.now();
  }
}


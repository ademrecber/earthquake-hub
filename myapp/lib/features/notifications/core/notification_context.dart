import 'package:flutter/foundation.dart';

/// Source of a notification event.
enum NotificationSource {
  fcmForeground,
  fcmBackground,
  notificationTap,
  fallback,
  manual,
  firestoreRealtime, // Real-time listener'dan gelen depremler (yeni keşfedilmiş)
}

extension NotificationSourceX on NotificationSource {
  bool get isFcm =>
      this == NotificationSource.fcmForeground ||
      this == NotificationSource.fcmBackground ||
      this == NotificationSource.notificationTap;
}

/// Shared context passed to every notification module.
@immutable
class NotificationContext {
  const NotificationContext({
    required this.source,
    required this.isBackground,
    this.metadata = const <String, dynamic>{},
  });

  final NotificationSource source;
  final bool isBackground;
  final Map<String, dynamic> metadata;

  /// Helper to safely read typed metadata.
  T? metadataOf<T>(String key) {
    final value = metadata[key];
    if (value is T) {
      return value;
    }
    return null;
  }
}


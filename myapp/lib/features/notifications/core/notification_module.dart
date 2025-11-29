import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_context.dart';

/// Base contract for every notification module.
abstract class NotificationModule<TPayload> {
  /// Unique type identifier used in FCM payloads and local dispatching.
  String get type;

  /// Build a module-specific payload from a remote message.
  Future<TPayload?> parseRemoteMessage(RemoteMessage message);

  /// Handle a parsed payload.
  Future<void> handlePayload(
    TPayload payload,
    NotificationContext context,
  );

  /// Entry point for local/manual dispatches.
  Future<void> handleDirectPayload(
    dynamic payload,
    NotificationContext context,
  ) async {
    if (payload is! TPayload) {
      if (kDebugMode) {
        print(
          'NotificationModule[$type] received incompatible payload: '
          '${payload.runtimeType}',
        );
      }
      return;
    }
    await handlePayload(payload, context);
  }
}


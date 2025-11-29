import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_context.dart';
import 'notification_module.dart';
import 'notification_registry.dart';

class NotificationEngine {
  NotificationEngine._();

  static final NotificationEngine instance = NotificationEngine._();

  final Map<String, NotificationModule<dynamic>> _modules = {};
  bool _isInitialized = false;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;

  /// Register a module. Re-registering a type overrides the previous module.
  void registerModule(NotificationModule<dynamic> module) {
    _modules[module.type] = module;
  }

  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }
    _ensureModulesRegistered();

    _foregroundSub = FirebaseMessaging.onMessage.listen(
      (message) {
        unawaited(
          _handleRemoteMessage(
            message,
            const NotificationContext(
              source: NotificationSource.fcmForeground,
              isBackground: false,
            ),
          ),
        );
      },
    );

    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) {
        unawaited(
          _handleRemoteMessage(
            message,
            const NotificationContext(
              source: NotificationSource.notificationTap,
              isBackground: false,
            ),
          ),
        );
      },
    );

    _isInitialized = true;
  }

  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
    _foregroundSub = null;
    _openedSub = null;
    _isInitialized = false;
  }

  Future<void> handleBackgroundMessage(RemoteMessage message) async {
    _ensureModulesRegistered();
    await _handleRemoteMessage(
      message,
      const NotificationContext(
        source: NotificationSource.fcmBackground,
        isBackground: true,
      ),
    );
  }

  Future<void> dispatchPayload<T>(
    String type,
    T payload, {
    required NotificationContext context,
  }) async {
    _ensureModulesRegistered();
    final module = _modules[type];
    if (module == null) {
      _logMissingModule(type);
      return;
    }

    try {
      await module.handleDirectPayload(payload, context);
    } catch (e, stack) {
      if (kDebugMode) {
        print('NotificationEngine dispatch error for $type: $e\n$stack');
      }
    }
  }

  Future<void> _handleRemoteMessage(
    RemoteMessage message,
    NotificationContext context,
  ) async {
    final type = message.data['type'] ?? message.notification?.title ?? '';
    
    if (type.isEmpty) {
      return;
    }

    final module = _modules[type];
    if (module == null) {
      _logMissingModule(type);
      return;
    }

    try {
      final payload = await module.parseRemoteMessage(message);
      if (payload == null) {
        return;
      }

      await module.handlePayload(payload, context);
    } catch (e) {
      if (kDebugMode) {
        print('🚨 NotificationEngine ERROR [$type]: $e');
      }
    }
  }

  void _ensureModulesRegistered() {
    NotificationModuleRegistry.ensureRegistered(registerModule);
  }

  void _logMissingModule(String type) {
    if (kDebugMode) {
      print('NotificationEngine: no module registered for type "$type"');
    }
  }
}


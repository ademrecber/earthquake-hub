import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/entities/earthquake_alert.dart';
import '../../data/services/full_screen_alert_native_bridge.dart';
import '../../data/services/full_screen_alert_storage.dart';
import '../pages/full_screen_alert_page.dart';

class FullScreenAlertController {
  FullScreenAlertController._();

  static FullScreenAlertController? _instance;
  static FullScreenAlertController get instance =>
      _instance ??= FullScreenAlertController._();

  GlobalKey<NavigatorState>? _navigatorKey;
  final List<EarthquakeAlert> _pendingAlerts = [];
  String? _activeAlertId;

  void attachNavigatorKey(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushPendingAlerts();
    });
  }

  void showAlert(EarthquakeAlert alert) {
    if (_activeAlertId == alert.id) return;

    final navigatorState = _navigatorKey?.currentState;
    final context = navigatorState?.context;
    final canRenderAlert = _isAppInForeground && navigatorState != null && context != null;

    if (!canRenderAlert) {
      _enqueueAlert(alert);
      FullScreenAlertNativeBridge.bringToForeground(alert);
      return;
    }

    _activeAlertId = alert.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!navigatorState.mounted) {
        _enqueueAlert(alert);
        _activeAlertId = null;
        return;
      }

      showGeneralDialog(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'Deprem Uyarısı',
        barrierColor: Colors.black87,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => FullScreenAlertPage(alert: alert),
        transitionBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ).whenComplete(() {
        _activeAlertId = null;
        _flushPendingAlerts();
      });
    });
  }

  void onAppResumed() {
    // CRITICAL: Uygulama açıldığında tüm pending alert'leri göster
    // _flushPendingAlerts() zaten storage'dan yükler ve gösterir
    unawaited(_flushPendingAlerts());
  }

  void clearActiveAlert() {
    _activeAlertId = null;
  }

  bool get _isAppInForeground {
    final binding = _bindingOrNull;
    if (binding == null) return false;
    return binding.lifecycleState == AppLifecycleState.resumed;
  }

  void _enqueueAlert(EarthquakeAlert alert) {
    _pendingAlerts.removeWhere((pending) => pending.id == alert.id);
    _pendingAlerts.add(alert);
    unawaited(FullScreenAlertStorage.addAlert(alert));
  }

  Future<void> _flushPendingAlerts() async {
    await _syncStoredAlerts();
    if (_pendingAlerts.isEmpty) return;
    final binding = _bindingOrNull;
    if (binding == null ||
        binding.lifecycleState != AppLifecycleState.resumed ||
        _navigatorKey?.currentState == null) {
      return;
    }

    final nextAlert = _pendingAlerts.removeAt(0);
    unawaited(FullScreenAlertStorage.removeAlert(nextAlert.id));
    showAlert(nextAlert);
  }

  Future<void> _syncStoredAlerts() async {
    try {
      final storedAlerts = await FullScreenAlertStorage.loadAlerts();
      for (final alert in storedAlerts) {
        final alreadyQueued =
            _pendingAlerts.any((pending) => pending.id == alert.id);
        if (!alreadyQueued) {
          _pendingAlerts.add(alert);
        }
      }
    } catch (_) {}
  }

  WidgetsBinding? get _bindingOrNull {
    try {
      return WidgetsBinding.instance;
    } catch (_) {
      return null;
    }
  }
}


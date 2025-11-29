// ignore_for_file: depend_on_referenced_packages

import 'dart:io';

import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:flutter_background_service_ios/flutter_background_service_ios.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:geolocator_apple/geolocator_apple.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';
import 'package:shared_preferences_foundation/shared_preferences_foundation.dart';

class DartPluginRegistrant {
  static bool _initialized = false;

  static void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    if (Platform.isAndroid) {
      _safeRegister(() => FlutterBackgroundServiceAndroid.registerWith(),
          'flutter_background_service_android');
      _safeRegister(
          () => AndroidFlutterLocalNotificationsPlugin.registerWith(),
          'flutter_local_notifications');
      _safeRegister(
          () => SharedPreferencesAndroid.registerWith(),
          'shared_preferences_android');
      _safeRegister(
          () => GeolocatorAndroid.registerWith(), 'geolocator_android');
    } else if (Platform.isIOS) {
      _safeRegister(
          () => FlutterBackgroundServiceIOS.registerWith(),
          'flutter_background_service_ios');
      _safeRegister(() => IOSFlutterLocalNotificationsPlugin.registerWith(),
          'flutter_local_notifications');
      _safeRegister(() => SharedPreferencesFoundation.registerWith(),
          'shared_preferences_foundation');
      _safeRegister(
          () => GeolocatorApple.registerWith(), 'geolocator_apple');
    }
  }

  static void _safeRegister(void Function() register, String pluginName) {
    try {
      register();
    } catch (err) {
      // ignore: avoid_print
      print(
        '`$pluginName` threw an error during background registration: $err',
      );
    }
  }
}


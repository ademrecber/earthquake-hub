// DISABLED: Firestore - Supabase'e geçiş yaptık, maliyet azaltma
// import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'domain/repositories/group_repository.dart';
import 'data/repositories/group_repository_impl.dart';
import 'data/services/group_qr_service.dart';
import 'data/services/group_notification_service.dart';
import 'data/services/group_safety_status_service.dart';
import 'data/services/group_location_service.dart';
import 'data/services/group_earthquake_notification_manager.dart';
import 'data/services/group_status_reminder_service.dart';
import 'presentation/bloc/group_bloc.dart';
import '../multi_location/data/services/multi_location_service.dart';
import '../../core/services/service_locator.dart';

// Aynı GetIt instance'ını kullan (sl ile aynı)
final groupSystemLocator = sl;

Future<void> setupGroupSystemModule() async {
  // Repository - Supabase kullanıyor (Firestore kaldırıldı)
  groupSystemLocator.registerLazySingleton<GroupRepository>(
    () => GroupRepositoryImpl(
      // firestore: FirebaseFirestore.instance, // DISABLED
      prefs: groupSystemLocator(),
    ),
  );

  // Services
  groupSystemLocator.registerLazySingleton<GroupQRService>(
    () => GroupQRService(
      repository: groupSystemLocator(),
    ),
  );

  groupSystemLocator.registerLazySingleton<GroupNotificationService>(
    () => GroupNotificationService(
      repository: groupSystemLocator(),
      // firestore: FirebaseFirestore.instance, // DISABLED - Supabase kullanıyoruz
      messaging: FirebaseMessaging.instance,
    ),
  );

  groupSystemLocator.registerLazySingleton<GroupSafetyStatusService>(
    () => GroupSafetyStatusService(
      repository: groupSystemLocator(),
      notificationService: groupSystemLocator(),
    ),
  );

  // GroupLocationService - MultiLocationService'e bağımlı
  // MultiLocationService service_locator.dart'ta kayıtlı olmalı (önce kaydedilmeli)
  groupSystemLocator.registerLazySingleton<GroupLocationService>(
    () => GroupLocationService(
      repository: groupSystemLocator(),
      locationService: groupSystemLocator<MultiLocationService>(),
    ),
  );

  // GroupEarthquakeNotificationManager - Deprem bildirim yöneticisi
  groupSystemLocator.registerLazySingleton<GroupEarthquakeNotificationManager>(
    () => GroupEarthquakeNotificationManager(
      repository: groupSystemLocator<GroupRepository>(),
      notificationService: groupSystemLocator<GroupNotificationService>(),
      safetyStatusService: groupSystemLocator<GroupSafetyStatusService>(),
    ),
  );

  // GroupStatusReminderService - Durum hatırlatma servisi
  groupSystemLocator.registerLazySingleton<GroupStatusReminderService>(
    () => GroupStatusReminderService(
      repository: groupSystemLocator<GroupRepository>(),
      notificationService: groupSystemLocator<GroupNotificationService>(),
    ),
  );

  // BLoC - Factory olarak register et (her kullanımda yeni instance)
  groupSystemLocator.registerFactory<GroupBloc>(
    () => GroupBloc(
      repository: groupSystemLocator<GroupRepository>(),
      qrService: groupSystemLocator<GroupQRService>(),
      safetyService: groupSystemLocator<GroupSafetyStatusService>(),
      locationService: groupSystemLocator<GroupLocationService>(),
    ),
  );
}


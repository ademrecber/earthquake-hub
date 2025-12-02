import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import 'location_service.dart';
import '../premium/premium_manager.dart';
import '../../features/earthquake/earthquake_injection.dart';
import '../../features/settings/settings_injection.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/map/map_injection.dart';
import '../../features/safe_areas/safe_areas_injection.dart';
import '../../features/group_system/group_system_injection.dart';
import '../../features/sos/sos_injection.dart';
import '../../features/multi_location/domain/repositories/multi_location_repository.dart';
import '../../features/multi_location/data/repositories/multi_location_repository_impl.dart';
import '../../features/multi_location/data/services/multi_location_service.dart';

final GetIt sl = GetIt.instance;

/// Kritik servislerin kayıtlı olup olmadığını kontrol et
/// Uygulama başlatılmadan önce çağrılmalı
void validateCriticalServices() {
  final criticalServices = <Type>[
    SharedPreferences,
    SettingsBloc,
  ];

  final missingServices = <Type>[];
  for (final serviceType in criticalServices) {
    if (!sl.isRegistered(instanceName: null, type: serviceType)) {
      missingServices.add(serviceType);
    }
  }

  if (missingServices.isNotEmpty) {
    final missingNames = missingServices.map((t) => t.toString()).join(', ');
    throw StateError(
      'CRITICAL: The following services are not registered: $missingNames. '
      'Please ensure setupServiceLocator() completed successfully.',
    );
  }
}

Future<void> setupServiceLocator() async {
  try {
    // External
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerLazySingleton(() => sharedPreferences);

    // Dio - Optimize edilmiş (Hızlı fail, hızlı retry)
    sl.registerLazySingleton(() {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 5), // 5 saniye (hızlı bağlan)
          receiveTimeout:
              const Duration(seconds: 10), // 10 saniye (cevap bekle)
          sendTimeout: const Duration(seconds: 5), // 5 saniye (veri gönder)
        ),
      );
      // Gerekirse Interceptor ekle
      return dio;
    });

    // Earthquake Module
    await setupEarthquakeModule();

    // Settings Module (KRİTİK - uygulama başlatılmadan önce yüklenmeli)
    await setupSettingsModule();

    // Map Module
    await setupMapDependencies();

    // Safe Areas Module
    await setupSafeAreasModule();

    // Multi-Location Module (Group System'den ÖNCE kaydet - dependency için)
    sl.registerLazySingleton<MultiLocationRepository>(
        () => MultiLocationRepositoryImpl());
    sl.registerLazySingleton<MultiLocationService>(
        () => MultiLocationService(sl<MultiLocationRepository>()));

    // Group System Module (MultiLocationService'e bağımlı)
    await setupGroupSystemModule();

    // SOS Module
    try {
      await setupSosModule();
    } catch (e) {
      if (kDebugMode) {
        print('❌ ServiceLocator: SOS Module setup failed: $e');
      }
      // Continue - SOS module is not critical for app startup
    }

    // Services
    // sl.registerLazySingleton<NotificationService>(
    //   () => NotificationService(),
    // );

    sl.registerLazySingleton<LocationService>(
      () => LocationService(),
    );

    // Premium Manager
    sl.registerSingleton<PremiumManager>(PremiumManager.instance);

    // Initialize premium status
    await PremiumManager.instance.loadPremiumStatus();

    // Auth Service (static class - no registration needed)
    // GoogleAuthService is accessed statically

    // KRİTİK: Tüm kritik servislerin yüklendiğini doğrula
    validateCriticalServices();

    if (kDebugMode) {
      print('✅ ServiceLocator: All critical services registered successfully');
    }
  } catch (e) {
    if (kDebugMode) {
      print('❌ ServiceLocator setup failed: $e');
    }
    rethrow; // Hata durumunda uygulama başlatılmamalı
  }
}

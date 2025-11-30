import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/service_locator.dart';
import 'data/datasources/safe_area_google_places_datasource.dart';
import 'data/datasources/safe_area_openstreetmap_datasource.dart';
import 'data/datasources/safe_area_local_datasource.dart';
import 'data/providers/openstreetmap_safe_area_provider.dart';
import 'data/providers/google_places_safe_area_provider.dart';
import 'domain/providers/safe_area_provider.dart';
import 'core/safe_area_config.dart';
import 'data/repositories/safe_area_repository_impl.dart';
import 'domain/repositories/safe_area_repository.dart';
import 'presentation/bloc/safe_area_bloc.dart';

final GetIt safeAreasLocator = sl; // Use the same GetIt instance

Future<void> setupSafeAreasModule() async {
  // Unregister old registrations for hot reload
  if (safeAreasLocator.isRegistered<SafeAreaRepository>()) {
    safeAreasLocator.unregister<SafeAreaRepository>();
  }
  if (safeAreasLocator.isRegistered<SafeAreaBloc>()) {
    safeAreasLocator.unregister<SafeAreaBloc>();
  }

  // DataSources (Provider'lar için gerekli)
  safeAreasLocator.registerLazySingleton<SafeAreaGooglePlacesDataSource>(
    () => SafeAreaGooglePlacesDataSourceImpl(dio: sl<Dio>()),
  );

  safeAreasLocator.registerLazySingleton<SafeAreaOpenStreetMapDataSource>(
    () => SafeAreaOpenStreetMapDataSourceImpl(dio: sl<Dio>()),
  );

  safeAreasLocator.registerLazySingleton<SafeAreaLocalDataSource>(
    () => SafeAreaLocalDataSourceImpl(
      sharedPreferences: sl<SharedPreferences>(),
    ),
  );

  // MODÜLER: Provider'ları config'den oluştur
  final providers = <SafeAreaProvider>[];

  // OpenStreetMap Provider (ücretsiz - varsayılan aktif)
  if (SafeAreaConfig.useOpenStreetMap) {
    providers.add(
      OpenStreetMapSafeAreaProvider(
        dataSource: sl<SafeAreaOpenStreetMapDataSource>(),
        enabled: true,
      ),
    );
  }

  // Google Places Provider (ücretli - varsayılan kapalı)
  if (SafeAreaConfig.useGooglePlaces) {
    providers.add(
      GooglePlacesSafeAreaProvider(
        dataSource: sl<SafeAreaGooglePlacesDataSource>(),
        enabled: true,
      ),
    );
  }

  // Repository - Provider listesini alır
  safeAreasLocator.registerLazySingleton<SafeAreaRepository>(
    () => SafeAreaRepositoryImpl(
      providers: providers,
      localDataSource: sl<SafeAreaLocalDataSource>(),
    ),
  );

  // Bloc (Factory - new instance each time)
  safeAreasLocator.registerFactory<SafeAreaBloc>(
    () => SafeAreaBloc(
      repository: sl<SafeAreaRepository>(),
    ),
  );
}


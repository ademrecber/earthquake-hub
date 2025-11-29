import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/service_locator.dart';
import 'data/datasources/safe_area_google_places_datasource.dart';
import 'data/datasources/safe_area_openstreetmap_datasource.dart';
import 'data/datasources/safe_area_local_datasource.dart';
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

  // DataSources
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

  // Repository
  safeAreasLocator.registerLazySingleton<SafeAreaRepository>(
    () => SafeAreaRepositoryImpl(
      googlePlacesDataSource: sl<SafeAreaGooglePlacesDataSource>(),
      openStreetMapDataSource: sl<SafeAreaOpenStreetMapDataSource>(),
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


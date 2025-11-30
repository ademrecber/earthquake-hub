import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';

import 'data/datasources/earthquake_remote_datasource.dart';
// DISABLED: Firestore datasource - Supabase'e geçiş yaptık, maliyet azaltma
// import 'data/datasources/earthquake_firestore_datasource.dart';
import 'data/repositories/earthquake_repository_impl.dart';
import 'domain/repositories/earthquake_repository.dart';
import 'domain/usecases/get_earthquakes_usecase.dart';
import 'presentation/bloc/earthquake_bloc.dart';
import '../../core/services/service_locator.dart';

// Aynı GetIt instance'ını kullan (sl ile aynı)
final GetIt earthquakeLocator = sl;

Future<void> setupEarthquakeModule() async {
  // Önce eski registration'ları temizle (hot reload için)
  if (earthquakeLocator.isRegistered<EarthquakeRepository>()) {
    earthquakeLocator.unregister<EarthquakeRepository>();
  }
  if (earthquakeLocator.isRegistered<GetEarthquakesUseCase>()) {
    earthquakeLocator.unregister<GetEarthquakesUseCase>();
  }
  if (earthquakeLocator.isRegistered<EarthquakeBloc>()) {
    earthquakeLocator.unregister<EarthquakeBloc>();
  }
  // DISABLED: Firestore datasource - Supabase'e geçiş yaptık
  // if (earthquakeLocator.isRegistered<EarthquakeFirestoreDataSource>()) {
  //   earthquakeLocator.unregister<EarthquakeFirestoreDataSource>();
  // }
  if (earthquakeLocator.isRegistered<EarthquakeRemoteDataSource>()) {
    earthquakeLocator.unregister<EarthquakeRemoteDataSource>();
  }

  // DataSources
  // DISABLED: Firestore datasource - Supabase'e geçiş yaptık, maliyet azaltma
  // earthquakeLocator.registerLazySingleton<EarthquakeFirestoreDataSource>(
  //   () => EarthquakeFirestoreDataSource(),
  // );

  // PRIMARY: Remote API (AFAD, USGS, EMSC)
  earthquakeLocator.registerLazySingleton<EarthquakeRemoteDataSource>(
    () => EarthquakeRemoteDataSourceImpl(dio: sl<Dio>()),
  );

  // Repositories
  earthquakeLocator.registerLazySingleton<EarthquakeRepository>(
    () => EarthquakeRepositoryImpl(
      // firestoreDataSource: sl<EarthquakeFirestoreDataSource>(), // DISABLED
      remoteDataSource: sl<EarthquakeRemoteDataSource>(),
    ),
  );

  // Use Cases
  earthquakeLocator.registerLazySingleton<GetEarthquakesUseCase>(
    () => GetEarthquakesUseCase(sl<EarthquakeRepository>()),
  );

  // Bloc
  earthquakeLocator.registerFactory<EarthquakeBloc>(
    () => EarthquakeBloc(
      getEarthquakesUseCase: sl<GetEarthquakesUseCase>(),
    ),
  );
}
import 'package:get_it/get_it.dart';
import 'domain/repositories/map_repository.dart';
import 'domain/usecases/get_earthquake_markers_usecase.dart';
import 'data/repositories/map_repository_impl.dart';
import 'presentation/bloc/map_bloc.dart';

final mapLocator = GetIt.instance;

Future<void> setupMapDependencies() async {
  // Repository
  mapLocator.registerLazySingleton<MapRepository>(
    () => MapRepositoryImpl(), // Firestore kullanıyor, remoteDataSource gerekmiyor
  );

  // Use Cases
  mapLocator.registerLazySingleton(
    () => GetEarthquakeMarkersUseCase(mapLocator()),
  );

  // BLoC
  mapLocator.registerFactory(
    () => MapBloc(getEarthquakeMarkersUseCase: mapLocator()),
  );
}
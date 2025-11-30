import 'package:get_it/get_it.dart';
import 'domain/repositories/map_repository.dart';
import 'domain/usecases/get_earthquake_markers_usecase.dart';
import 'data/repositories/map_repository_impl.dart';
import 'presentation/bloc/map_bloc.dart';
import '../earthquake/earthquake_injection.dart';
import '../earthquake/domain/repositories/earthquake_repository.dart';

final mapLocator = GetIt.instance;

Future<void> setupMapDependencies() async {
  // Repository - EarthquakeRepository'yi kullanıyor (Firestore kaldırıldı)
  mapLocator.registerLazySingleton<MapRepository>(
    () => MapRepositoryImpl(earthquakeRepository: earthquakeLocator<EarthquakeRepository>()),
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
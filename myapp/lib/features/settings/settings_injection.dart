import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/datasources/settings_local_datasource.dart';
import 'data/repositories/settings_repository_impl.dart';
import 'domain/repositories/settings_repository.dart';
import 'domain/usecases/get_settings_usecase.dart';
import 'domain/usecases/save_settings_usecase.dart';
import 'presentation/bloc/settings_bloc.dart';
import '../../core/services/service_locator.dart';

final GetIt settingsLocator = GetIt.instance;

Future<void> setupSettingsModule() async {
  // DataSources
  settingsLocator.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(
      sharedPreferences: sl<SharedPreferences>(),
    ),
  );

  // Repositories
  settingsLocator.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(
      localDataSource: settingsLocator<SettingsLocalDataSource>(),
    ),
  );

  // Use Cases
  settingsLocator.registerLazySingleton<GetSettingsUseCase>(
    () => GetSettingsUseCase(settingsLocator<SettingsRepository>()),
  );

  settingsLocator.registerLazySingleton<SaveSettingsUseCase>(
    () => SaveSettingsUseCase(settingsLocator<SettingsRepository>()),
  );

  // Bloc
  settingsLocator.registerFactory<SettingsBloc>(
    () => SettingsBloc(
      getSettingsUseCase: settingsLocator<GetSettingsUseCase>(),
      saveSettingsUseCase: settingsLocator<SaveSettingsUseCase>(),
    ),
  );
}
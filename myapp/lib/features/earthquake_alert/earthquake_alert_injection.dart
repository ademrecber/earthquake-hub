import 'package:get_it/get_it.dart';

import 'data/services/background_alert_service.dart';
import 'data/services/alert_notification_service.dart';
import 'data/repositories/alert_repository_impl.dart';
import 'domain/repositories/alert_repository.dart';

final alertLocator = GetIt.instance;

void setupAlertDependencies() {
  // Repositories
  alertLocator.registerLazySingleton<AlertRepository>(
    () => AlertRepositoryImpl(),
  );

  // Services
  alertLocator.registerLazySingleton<BackgroundAlertService>(
    () => BackgroundAlertService.instance,
  );

  alertLocator.registerLazySingleton<AlertNotificationService>(
    () => AlertNotificationService(),
  );
}
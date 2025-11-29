import 'notification_module.dart';
import '../modules/earthquake_alert_notification_module.dart';
import '../modules/sos_notification_module.dart';
import '../../group_system/presentation/modules/group_notification_module.dart';
import '../../group_system/group_system_injection.dart';
import '../../group_system/domain/repositories/group_repository.dart';
import '../../group_system/data/services/group_notification_service.dart';
import '../../group_system/data/services/group_earthquake_notification_manager.dart';

typedef NotificationModuleRegistrar = void Function(
  NotificationModule<dynamic> module,
);

/// Registers all built-in notification modules exactly once.
class NotificationModuleRegistry {
  static bool _registered = false;

  static void ensureRegistered(NotificationModuleRegistrar registrar) {
    if (_registered) {
      return;
    }

    registrar(EarthquakeAlertNotificationModule());
    registrar(SosNotificationModule());

    // Grup bildirim modülü - Service Locator'dan al
    try {
      final repository = groupSystemLocator<GroupRepository>();
      final notificationService = groupSystemLocator<GroupNotificationService>();
      final earthquakeManager = groupSystemLocator<GroupEarthquakeNotificationManager>();
      
      registrar(GroupNotificationModule(
        repository: repository,
        notificationService: notificationService,
        earthquakeManager: earthquakeManager,
      ));
    } catch (e) {
      // Grup sistemi henüz initialize edilmemiş - sessizce geç
      // Uygulama başlatıldığında tekrar denenecek
    }

    _registered = true;
  }
}


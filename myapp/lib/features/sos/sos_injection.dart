import 'package:get_it/get_it.dart';
import 'package:flutter/foundation.dart';
import 'domain/repositories/sos_repository.dart';
import 'data/repositories/sos_repository_impl.dart';
import 'data/services/sos_service.dart';
import 'presentation/bloc/sos_bloc.dart';
import '../../core/services/service_locator.dart';

final GetIt sosLocator = sl;

Future<void> setupSosModule() async {
  if (kDebugMode) {
    print('🆘 SOS Module: Başlatılıyor...');
  }

  try {
    // Repository
    sosLocator.registerLazySingleton<SosRepository>(
      () => SosRepositoryImpl(),
    );

    // Service
    sosLocator.registerLazySingleton<SosService>(
      () => SosService(
        sosLocator<SosRepository>(),
      ),
    );

    // Bloc (Factory - her sayfa için yeni instance)
    sosLocator.registerFactory<SosBloc>(
      () => SosBloc(
        sosService: sosLocator<SosService>(),
      ),
    );

    if (kDebugMode) {
      print('✅ SOS Module: Başarıyla başlatıldı');
    }
  } catch (e) {
    if (kDebugMode) {
      print('❌ SOS Module: Başlatma hatası: $e');
    }
    rethrow;
  }
}


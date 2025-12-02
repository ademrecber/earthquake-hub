import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../data/services/sos_service.dart';
import '../../domain/entities/sos_call_entity.dart';
import 'sos_event.dart';
import 'sos_state.dart';

class SosBloc extends Bloc<SosEvent, SosState> {
  final SosService _sosService;
  StreamSubscription<List<SosCallEntity>>? _nearbySosSubscription;

  SosBloc({
    required SosService sosService,
  })  : _sosService = sosService,
        super(SosInitial()) {
    on<LoadActiveSosCall>(_onLoadActiveSosCall);
    on<LoadActiveSosCallForUser>(_onLoadActiveSosCallForUser);
    on<SendSosCall>(_onSendSosCall);
    on<LoadNearbySosCalls>(_onLoadNearbySosCalls);
    on<WatchNearbySosCalls>(_onWatchNearbySosCalls);
    on<AcceptHelp>(_onAcceptHelp);
    on<ConfirmHelp>(_onConfirmHelp);
    on<CancelSosCall>(_onCancelSosCall);
    on<CompleteSosCall>(_onCompleteSosCall);
    on<LoadSosHistory>(_onLoadSosHistory);
  }

  Future<void> _onLoadActiveSosCall(
    LoadActiveSosCall event,
    Emitter<SosState> emit,
  ) async {
    // Sadece SosLoading emit etme, mevcut state'i korumaya çalış
    // emit(SosLoading());
    try {
      final sosCall = await _sosService.getActiveSosCall();
      if (sosCall != null) {
        emit(SosActiveCallLoaded(sosCall));
      } else {
        emit(SosNoActiveCall());
      }
    } catch (e) {
      // Hata durumunda sadece debug log bas, UI'ı bozma
      debugPrint('⚠️ [SOS] getActiveSosCall hatası: $e');
      // emit(SosError(e.toString())); // UI'da sürekli hata gösterme

      // Eğer mevcut state zaten geçerli bir state ise, onu koru veya sessizce NoActiveCall yap
      if (state is! SosActiveCallLoaded &&
          state is! SosActiveCallWithNearbyLoaded) {
        emit(SosNoActiveCall()); // Varsayılan olarak aktif çağrı yok kabul et
      }
    }
  }

  Future<void> _onLoadActiveSosCallForUser(
    LoadActiveSosCallForUser event,
    Emitter<SosState> emit,
  ) async {
    // emit(SosLoading()); // Loading state UI'ı sürekli resetliyor olabilir
    try {
      final sosCall = await _sosService.getActiveSosCallForUser(event.userId);
      if (sosCall != null) {
        emit(SosActiveCallLoaded(sosCall));
      } else {
        emit(SosNoActiveCall());
      }
    } catch (e) {
      debugPrint('⚠️ [SOS] getActiveSosCallForUser hatası: $e');
      // emit(SosError(e.toString()));
      if (state is! SosActiveCallLoaded &&
          state is! SosActiveCallWithNearbyLoaded) {
        emit(SosNoActiveCall());
      }
    }
  }

  Future<void> _onSendSosCall(
    SendSosCall event,
    Emitter<SosState> emit,
  ) async {
    emit(SosLoading());
    try {
      final callId = await _sosService.sendSosCall(
        userName: event.userName,
        phone: event.phone,
        message: event.message,
        latitude: event.latitude,
        longitude: event.longitude,
      );

      debugPrint('✅ [SOS] SOS çağrısı gönderildi: $callId');

      // Atomic işlem olduğu için delay'e gerek yok, hemen yükle
      try {
        final sosCall = await _sosService.getActiveSosCall();
        if (sosCall != null) {
          debugPrint('✅ [SOS] Aktif SOS çağrısı yüklendi: ${sosCall.id}');
          emit(SosActiveCallLoaded(sosCall));
        } else {
          // Free kullanıcı veya aktif çağrı yok
          debugPrint(
              '⚠️ [SOS] Aktif SOS çağrısı bulunamadı (free kullanıcı olabilir)');
          emit(SosCallSent(callId));
        }
      } catch (e) {
        debugPrint('⚠️ [SOS] getActiveSosCall hatası: $e');
        emit(SosCallSent(callId));
      }
    } catch (e) {
      debugPrint('❌ [SOS] SOS gönderme hatası: $e');
      emit(SosError(e.toString()));
    }
  }

  Future<void> _onLoadNearbySosCalls(
    LoadNearbySosCalls event,
    Emitter<SosState> emit,
  ) async {
    // Aktif SOS'u koru - sadece yakındaki SOS'ları yükle
    // Mevcut state'i kontrol et, eğer aktif SOS varsa koru
    SosCallEntity? activeSosCall;
    if (state is SosActiveCallLoaded) {
      activeSosCall = (state as SosActiveCallLoaded).sosCall;
    } else if (state is SosActiveCallWithNearbyLoaded) {
      // Zaten birleşik state varsa, aktif çağrıyı koru
      activeSosCall = (state as SosActiveCallWithNearbyLoaded).activeSosCall;
    }

    try {
      debugPrint(
          '🔍 [SOS] Yakındaki SOS\'lar yükleniyor: ${event.latitude}, ${event.longitude}, ${event.radiusKm}km');
      final sosCalls = await _sosService.getNearbySosCalls(
        latitude: event.latitude,
        longitude: event.longitude,
        radiusKm: event.radiusKm,
      );

      debugPrint(
          '✅ [SOS] Yakındaki SOS\'lar yüklendi: ${sosCalls.length} adet');

      // Aktif SOS varsa onu koruyarak yakındaki SOS'ları göster
      if (activeSosCall != null) {
        // Aktif SOS'u koru, yakındaki SOS'ları da göster
        // State'i birleştir: hem aktif SOS hem yakındaki SOS'lar
        emit(SosActiveCallWithNearbyLoaded(
          activeSosCall: activeSosCall,
          nearbySosCalls: sosCalls,
        ));
      } else {
        emit(SosNearbyCallsLoaded(sosCalls));
      }
    } catch (e) {
      debugPrint('⚠️ [SOS] Yakındaki SOS\'lar yüklenemedi: $e');
      // Hata durumunda aktif SOS'u koru
      if (activeSosCall != null) {
        emit(SosActiveCallLoaded(activeSosCall));
      } else {
        // Aktif SOS yoksa ve hata varsa, hata state'i göster
        // Ama yakındaki SOS'lar yüklenemese bile UI'ı boş bırakma
        emit(SosNoActiveCall());
      }
    }
  }

  Future<void> _onAcceptHelp(
    AcceptHelp event,
    Emitter<SosState> emit,
  ) async {
    try {
      await _sosService.acceptHelp(event.callId);
      emit(SosHelpAccepted());
    } catch (e) {
      emit(SosError(e.toString()));
    }
  }

  Future<void> _onConfirmHelp(
    ConfirmHelp event,
    Emitter<SosState> emit,
  ) async {
    try {
      await _sosService.confirmHelp(event.callId);
      emit(SosHelpConfirmed());
    } catch (e) {
      emit(SosError(e.toString()));
    }
  }

  Future<void> _onCancelSosCall(
    CancelSosCall event,
    Emitter<SosState> emit,
  ) async {
    // Mevcut aktif SOS'u koru, hata olursa geri dönebilmek için
    final currentState = state;
    emit(SosLoading());
    try {
      await _sosService.cancelSosCall(event.callId);
      // İptal başarılı - aktif SOS yok artık
      emit(SosNoActiveCall());
      debugPrint('✅ [SosBloc] SOS iptal edildi state güncellendi');

      // Premium kullanıcılar için geçmişi otomatik yenile (eğer history tab aktifse)
      // NOT: History tab kendi listener'ında handle ediyor, burada sadece state emit ediyoruz
      emit(SosCallCancelled(event.callId));
    } catch (e) {
      emit(SosError('SOS iptal edilemedi: ${e.toString()}'));
      // Hata durumunda eski state'e geri dön (veya aktif SOS'u tekrar yükle)
      if (currentState is SosActiveCallLoaded) {
        emit(SosActiveCallLoaded(currentState.sosCall));
      } else if (currentState is SosActiveCallWithNearbyLoaded) {
        emit(SosActiveCallWithNearbyLoaded(
          activeSosCall: currentState.activeSosCall,
          nearbySosCalls: currentState.nearbySosCalls,
        ));
      } else {
        // Eğer önceki state bilinmiyorsa tekrar yükle
        add(LoadActiveSosCall());
      }
    }
  }

  Future<void> _onCompleteSosCall(
    CompleteSosCall event,
    Emitter<SosState> emit,
  ) async {
    emit(SosLoading());
    try {
      await _sosService.completeSosCall(event.callId);
      // Tamamlandı - aktif SOS yok artık
      emit(SosNoActiveCall());
      // NOT: LoadSosHistory() event'ini UI tarafında handle et
      // Çünkü sadece Tab 2 aktifken yüklenmeli
    } catch (e) {
      emit(SosError('SOS tamamlanamadı: ${e.toString()}'));
      // Hata olsa bile aktif SOS'u tekrar yüklemeyi dene
      add(LoadActiveSosCall());
    }
  }

  Future<void> _onLoadSosHistory(
    LoadSosHistory event,
    Emitter<SosState> emit,
  ) async {
    emit(SosLoading());
    try {
      final sosCalls = await _sosService.getUserSosHistory();
      emit(SosHistoryLoaded(sosCalls));
    } catch (e) {
      emit(SosError(e.toString()));
    }
  }

  /// REALTIME STREAM: Yakındaki SOS'ları canlı dinle
  Future<void> _onWatchNearbySosCalls(
    WatchNearbySosCalls event,
    Emitter<SosState> emit,
  ) async {
    // Eski subscription'ı kapat
    await _nearbySosSubscription?.cancel();

    try {
      // Realtime stream başlat
      final stream = _sosService.watchNearbySosCalls(
        latitude: event.latitude,
        longitude: event.longitude,
        radiusKm: event.radiusKm,
      );

      _nearbySosSubscription = stream.listen(
        (sosCalls) {
          debugPrint(
              '🔄 [SOS] Realtime güncelleme: ${sosCalls.length} adet yakındaki SOS');

          // CRITICAL: Async gap kontrolü - emit.isDone kontrolü yap
          if (emit.isDone) {
            debugPrint('⚠️ [SOS] Event handler tamamlanmış, emit atlanıyor');
            return;
          }

          // Mevcut state'i kontrol et
          final currentState = state;
          SosCallEntity? activeSosCall;

          if (currentState is SosActiveCallLoaded) {
            activeSosCall = currentState.sosCall;
          } else if (currentState is SosActiveCallWithNearbyLoaded) {
            activeSosCall = currentState.activeSosCall;
          }

          // Aktif SOS varsa birleştirilmiş state, yoksa sadece yakındaki
          if (activeSosCall != null) {
            emit(SosActiveCallWithNearbyLoaded(
              activeSosCall: activeSosCall,
              nearbySosCalls: sosCalls,
            ));
          } else {
            emit(SosNearbyCallsUpdated(sosCalls));
          }
        },
        onError: (error) {
          debugPrint('❌ [SOS] Realtime stream hatası: $error');
          // Hata durumunda mevcut state'i koru
        },
      );

      debugPrint('✅ [SOS] Realtime stream başlatıldı');
    } catch (e) {
      debugPrint('❌ [SOS] Realtime stream başlatılamadı: $e');
      // Hata durumunda event-based yükleme yap
      add(LoadNearbySosCalls(
        latitude: event.latitude,
        longitude: event.longitude,
        radiusKm: event.radiusKm,
      ));
    }
  }

  @override
  Future<void> close() {
    _nearbySosSubscription?.cancel();
    _sosService.dispose();
    return super.close();
  }
}

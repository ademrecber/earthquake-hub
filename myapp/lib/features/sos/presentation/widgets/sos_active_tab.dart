import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../bloc/sos_state.dart';
import '../services/sos_location_service.dart';
import 'active_tab/active_tab_content.dart';

/// Tab 1: Aktif SOS'lar (kendi aktif + yakındaki diğer kullanıcıların) + SOS Gönder butonu
class SosActiveTab extends StatefulWidget {
  final Position? currentPosition;
  final TabController? tabController;
  final bool autoStart;
  final String? defaultMessage;

  const SosActiveTab({
    super.key,
    required this.currentPosition,
    required this.tabController,
    this.autoStart = false,
    this.defaultMessage,
  });

  @override
  State<SosActiveTab> createState() => _SosActiveTabState();
}

class _SosActiveTabState extends State<SosActiveTab> {
  bool _hasLoadedInitial = false;
  int? _lastTabIndex;
  bool _hasLoadedNearbyAfterCancel = false; // İptal sonrası sadece bir kez yükle
  
  // REALTIME STREAM OPTIMIZATION
  // NOT: Stream SosBloc'ta yönetiliyor, burada sadece debounce ve konum takibi var
  Timer? _debounceTimer;
  Position? _lastStreamPosition;
  static const Duration _debounceDuration = Duration(seconds: 2);
  static const double _minDistanceForRefresh = 500.0; // 500 metre

  @override
  void initState() {
    super.initState();
    _lastTabIndex = widget.tabController?.index;
    widget.tabController?.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.tabController != null &&
          widget.tabController!.index == 0) {
        _loadInitialData();
      }
    });
  }

  @override
  void reassemble() {
    super.reassemble();
    // Hot reload sırasında state'i resetle
    _hasLoadedInitial = false;
    if (widget.tabController?.index == 0 && widget.currentPosition != null) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    widget.tabController?.removeListener(_onTabChanged);
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    final currentIndex = widget.tabController?.index;
    if (currentIndex == 0 && _lastTabIndex != 0) {
      _lastTabIndex = 0;
      _hasLoadedInitial = false;
      _loadInitialData();
    }
  }

  @override
  void didUpdateWidget(SosActiveTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Konum değişikliğini kontrol et
    final oldPos = oldWidget.currentPosition;
    final newPos = widget.currentPosition;
    
    final positionNowAvailable = newPos != null && oldPos == null;
    
    // Mesafe kontrolü (gereksiz istekleri önlemek için)
    bool significantChange = false;
    if (newPos != null && oldPos != null) {
      final distance = Geolocator.distanceBetween(
        oldPos.latitude,
        oldPos.longitude,
        newPos.latitude,
        newPos.longitude,
      );
      // 500 metreden fazla değişim varsa yenile
      if (distance > _minDistanceForRefresh) {
        significantChange = true;
      }
    }

    if ((significantChange || positionNowAvailable) &&
        widget.tabController?.index == 0 &&
        widget.currentPosition != null) {
      if (!_hasLoadedInitial || positionNowAvailable) {
        debugPrint('🔄 [SOS] Konum önemli ölçüde değişti (>500m), veriler yenileniyor...');
        _hasLoadedInitial = false;
        
        // Realtime stream'i yeniden başlat
        if (significantChange) {
          _startRealtimeStream(widget.currentPosition!);
        }
        
        // Build sırasında tetiklenecek
      } else if (significantChange) {
        // Debounce ile yenile (gereksiz istekleri önle)
        _debouncedRefresh(widget.currentPosition!);
      }
    }
  }

  void _loadInitialData() {
    if (_hasLoadedInitial) {
      debugPrint('⚠️ [SOS] _loadInitialData: Zaten yüklenmiş, atlanıyor');
      return;
    }
    if (!mounted || widget.tabController?.index != 0) {
      debugPrint('⚠️ [SOS] _loadInitialData: Mounted değil veya tab 0 değil');
      return;
    }

    _hasLoadedInitial = true;
    debugPrint('✅ [SOS] _loadInitialData: Başlatılıyor...');
    debugPrint('📍 [SOS] Konum: ${widget.currentPosition?.latitude}, ${widget.currentPosition?.longitude}');
    
    // Context'i Future.microtask içinde kullan
    Future.microtask(() {
      if (!mounted) {
        debugPrint('⚠️ [SOS] _loadInitialData: Future.microtask içinde mounted değil');
        return;
      }
      final bloc = context.read<SosBloc>();
      
      debugPrint('✅ [SOS] Aktif SOS çağrısı yükleniyor...');
      // Aktif SOS'u yükle
      bloc.add(LoadActiveSosCall());
      
      // Konum varsa yakındaki SOS'ları yükle
      if (widget.currentPosition != null) {
        debugPrint('✅ [SOS] Yakındaki SOS\'lar yükleniyor: ${widget.currentPosition!.latitude}, ${widget.currentPosition!.longitude}');
        
        // İlk yükleme: Event-based (hızlı)
        bloc.add(
          LoadNearbySosCalls(
            latitude: widget.currentPosition!.latitude,
            longitude: widget.currentPosition!.longitude,
            radiusKm: 30.0,
          ),
        );
        
        // Sonra realtime stream başlat
        _startRealtimeStream(widget.currentPosition!);
      } else {
        debugPrint('⚠️ [SOS] Konum null, yakındaki SOS\'lar yüklenemiyor');
      }
    });
  }
  
  /// REALTIME STREAM: Yakındaki SOS'ları canlı dinle
  /// NOT: Stream SosBloc'ta yönetiliyor, burada sadece event gönderiyoruz
  void _startRealtimeStream(Position position) {
    // Eğer konum önemli ölçüde değişmediyse, yeniden başlatma
    if (_lastStreamPosition != null) {
      final distance = Geolocator.distanceBetween(
        _lastStreamPosition!.latitude,
        _lastStreamPosition!.longitude,
        position.latitude,
        position.longitude,
      );
      
      // 500 metreden az değişim varsa stream'i yeniden başlatma
      if (distance < _minDistanceForRefresh) {
        debugPrint('📍 [SOS] Konum değişimi minimal (<500m), stream devam ediyor');
        return;
      }
    }
    
    // Yeni stream başlat
    _lastStreamPosition = position;
    
    debugPrint('🔄 [SOS] Realtime stream başlatılıyor: ${position.latitude}, ${position.longitude}');
    
    // SosBloc'a watch event gönder (SosBloc stream'i yönetir)
    if (mounted) {
      final bloc = context.read<SosBloc>();
      bloc.add(
        WatchNearbySosCalls(
          latitude: position.latitude,
          longitude: position.longitude,
          radiusKm: 30.0,
        ),
      );
    }
  }
  
  /// DEBOUNCE: Konum değişikliklerinde gereksiz istekleri önle
  void _debouncedRefresh(Position position) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (!mounted || widget.tabController?.index != 0) return;
      
      final bloc = context.read<SosBloc>();
      bloc.add(
        LoadNearbySosCalls(
          latitude: position.latitude,
          longitude: position.longitude,
          radiusKm: 30.0,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Konum değiştiğinde ve daha önce yüklenmemişse yükle
    // NOT: didUpdateWidget içinde addPostFrameCallback kullanmak yerine,
    // build içinde kontrol ediyoruz (daha güvenli)
    if (!_hasLoadedInitial &&
        widget.tabController?.index == 0) {
      // Konum null olsa bile yükleme yap (aktif SOS için konum gerekmez)
      // Konum geldiğinde yakındaki SOS'lar otomatik yüklenecek
      Future.microtask(() {
        if (mounted && widget.tabController?.index == 0) {
          _loadInitialData();
        }
      });
    }
    
    return BlocListener<SosBloc, SosState>(
      listenWhen: (previous, current) {
        // Sadece state değişikliğinde dinle (duplicate event'leri önle)
        if (previous == current) return false;
        
        // SOS gönderildikten sonra aktif SOS yüklendiğinde yakındaki SOS'ları da yükle
        if (current is SosActiveCallLoaded && previous is! SosActiveCallLoaded) {
          return true;
        }
        if (current is SosCallSent && previous is! SosCallSent) {
          return true;
        }
        
        // SOS iptal/tamamlandıktan sonra yakındaki SOS'ları yükle (sadece bir kez)
        // CRITICAL: Önceki state aktif SOS varken, şimdi yoksa iptal edilmiş demektir
        final wasActive = previous is SosActiveCallLoaded || 
                         previous is SosActiveCallWithNearbyLoaded;
        final isNoActive = current is SosNoActiveCall ||
                          current is SosCallCancelled ||
                          current is SosCallCompleted;
        
        // İptal/tamamlama durumunda sadece bir kez dinle
        if (wasActive && isNoActive && !_hasLoadedNearbyAfterCancel) {
          return true; // İlk iptal/tamamlama - yakındaki SOS'ları yükle
        }
        
        // Aktif SOS geldiğinde flag'i sıfırla (yeni SOS gönderildi, tekrar yüklenebilir)
        if ((current is SosActiveCallLoaded || current is SosActiveCallWithNearbyLoaded) &&
            (previous is SosNoActiveCall || previous is SosCallCancelled || previous is SosCallCompleted)) {
          _hasLoadedNearbyAfterCancel = false; // Yeni SOS gönderildi, flag sıfırla
        }
        
        return false;
      },
      listener: (context, state) {
        final bloc = context.read<SosBloc>();
        
        // SOS gönderildikten sonra yakındaki SOS'ları yükle
        if ((state is SosActiveCallLoaded || state is SosCallSent) && 
            widget.currentPosition != null) {
          debugPrint('🔄 [SOS] SOS gönderildi, yakındaki SOS\'lar yükleniyor...');
          _hasLoadedNearbyAfterCancel = false; // Yeni SOS gönderildi, flag sıfırla
          Future.microtask(() {
            if (mounted && widget.currentPosition != null) {
              bloc.add(
                LoadNearbySosCalls(
                  latitude: widget.currentPosition!.latitude,
                  longitude: widget.currentPosition!.longitude,
                  radiusKm: 30.0,
                ),
              );
            }
          });
        }
        
        // SOS iptal/tamamlandıktan sonra yakındaki SOS'ları yükle (sadece bir kez)
        if ((state is SosNoActiveCall ||
                state is SosCallCancelled ||
                state is SosCallCompleted) &&
            widget.tabController != null &&
            widget.tabController!.index == 0 &&
            !_hasLoadedNearbyAfterCancel) {
          // Flag'i hemen set et (sürekli yükleme önle)
          _hasLoadedNearbyAfterCancel = true;
          debugPrint('✅ [SOS] İptal/tamamlama tespit edildi, yakındaki SOS\'lar bir kez yüklenecek');
          
          // Konum null olsa bile merkezi servisten almayı dene
          Future.microtask(() async {
            if (!mounted ||
                widget.tabController == null ||
                widget.tabController!.index != 0) {
              _hasLoadedNearbyAfterCancel = false; // İptal edildi, flag sıfırla
              return;
            }
            
            // Önce widget'tan konumu kontrol et
            Position? position = widget.currentPosition;
            
            // Eğer konum null ise, merkezi servisten al
            if (position == null) {
              final locationService = SosLocationService();
              position = await locationService.getCurrentLocation(forceRefresh: false);
            }
            
            // Konum varsa yakındaki SOS'ları yükle (sadece bir kez)
            if (position != null && mounted) {
              debugPrint('🔄 [SOS] SOS iptal/tamamlandı, yakındaki SOS\'lar yükleniyor (tek seferlik)...');
              bloc.add(
                LoadNearbySosCalls(
                  latitude: position.latitude,
                  longitude: position.longitude,
                  radiusKm: 30.0,
                ),
              );
            } else {
              debugPrint('⚠️ [SOS] Konum alınamadı, yakındaki SOS\'lar yüklenemiyor');
              _hasLoadedNearbyAfterCancel = false; // Konum alınamadı, flag sıfırla (tekrar deneyebilir)
            }
          });
        }
      },
      child: BlocBuilder<SosBloc, SosState>(
        buildWhen: (previous, current) {
          if (current is SosHistoryLoaded) return false;
          return true;
        },
        builder: (context, state) {
          return ActiveTabContent(
            state: state,
            currentPosition: widget.currentPosition,
            autoStart: widget.autoStart,
            defaultMessage: widget.defaultMessage,
          );
        },
      ),
    );
  }
}

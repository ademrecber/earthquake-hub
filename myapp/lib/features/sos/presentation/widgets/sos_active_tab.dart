import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../bloc/sos_state.dart';
import '../services/sos_location_service.dart';
import 'active_tab/active_tab_content.dart';

/// Tab 1: Aktif SOS'lar (kendi aktif + yakındaki diğer kullanıcıların) + SOS Gönder butonu
class SosActiveTab extends StatefulWidget {
  final Position? currentPosition;
  final TabController? tabController;

  const SosActiveTab({
    super.key,
    required this.currentPosition,
    required this.tabController,
  });

  @override
  State<SosActiveTab> createState() => _SosActiveTabState();
}

class _SosActiveTabState extends State<SosActiveTab> {
  bool _hasLoadedInitial = false;
  int? _lastTabIndex;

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
    // Konum değiştiğinde veya null'dan değere geçtiğinde yakındaki SOS'ları yükle
    // NOT: didUpdateWidget içinde addPostFrameCallback kullanmak sonsuz döngüye neden olabilir
    // Bu yüzden sadece flag reset ediyoruz, yükleme işlemi build içinde veya stream listener'da yapılacak
    final positionChanged = widget.currentPosition != oldWidget.currentPosition;
    final positionNowAvailable = widget.currentPosition != null && oldWidget.currentPosition == null;
    
    if ((positionChanged || positionNowAvailable) &&
        widget.tabController?.index == 0 &&
        widget.currentPosition != null) {
      // Sadece bir kez yüklemek için flag kontrolü
      if (!_hasLoadedInitial || positionNowAvailable) {
        debugPrint('🔄 [SOS] Konum değişti veya yeni konum alındı, flag reset ediliyor...');
        // Flag reset et, yükleme işlemi build içinde veya stream listener'da yapılacak
        _hasLoadedInitial = false;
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
        bloc.add(
          LoadNearbySosCalls(
            latitude: widget.currentPosition!.latitude,
            longitude: widget.currentPosition!.longitude,
            radiusKm: 30.0,
          ),
        );
      } else {
        debugPrint('⚠️ [SOS] Konum null, yakındaki SOS\'lar yüklenemiyor');
      }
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
        
        // SOS iptal/tamamlandıktan sonra yakındaki SOS'ları yükle
        if ((current is SosNoActiveCall && previous is! SosNoActiveCall) ||
            (current is SosCallCancelled && previous is! SosCallCancelled) ||
            (current is SosCallCompleted && previous is! SosCallCompleted)) {
          return true;
        }
        
        return false;
      },
      listener: (context, state) {
        final bloc = context.read<SosBloc>();
        
        // SOS gönderildikten sonra yakındaki SOS'ları yükle
        if ((state is SosActiveCallLoaded || state is SosCallSent) && 
            widget.currentPosition != null) {
          debugPrint('🔄 [SOS] SOS gönderildi, yakındaki SOS\'lar yükleniyor...');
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
        
        // SOS iptal/tamamlandıktan sonra yakındaki SOS'ları yükle
        if ((state is SosNoActiveCall ||
                state is SosCallCancelled ||
                state is SosCallCompleted) &&
            widget.tabController != null &&
            widget.tabController!.index == 0) {
          // Konum null olsa bile merkezi servisten almayı dene
          Future.microtask(() async {
            if (!mounted ||
                widget.tabController == null ||
                widget.tabController!.index != 0) {
              return;
            }
            
            // Önce widget'tan konumu kontrol et
            Position? position = widget.currentPosition;
            
            // Eğer konum null ise, merkezi servisten al
            if (position == null) {
              final locationService = SosLocationService();
              position = await locationService.getCurrentLocation(forceRefresh: false);
            }
            
            // Konum varsa yakındaki SOS'ları yükle
            if (position != null && mounted) {
              debugPrint('🔄 [SOS] SOS iptal/tamamlandı, yakındaki SOS\'lar yükleniyor...');
              bloc.add(
                LoadNearbySosCalls(
                  latitude: position.latitude,
                  longitude: position.longitude,
                  radiusKm: 30.0,
                ),
              );
            } else {
              debugPrint('⚠️ [SOS] Konum alınamadı, yakındaki SOS\'lar yüklenemiyor');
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
          );
        },
      ),
    );
  }
}

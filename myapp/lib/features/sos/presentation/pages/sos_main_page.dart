import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../widgets/sos_active_tab.dart';
import '../widgets/sos_history_tab.dart';
import '../services/sos_location_service.dart';

/// Ana SOS sayfası - Minimal ve modüler
class SosMainPage extends StatefulWidget {
  const SosMainPage({super.key});

  @override
  State<SosMainPage> createState() => _SosMainPageState();
}

class _SosMainPageState extends State<SosMainPage>
    with SingleTickerProviderStateMixin {
  final SosLocationService _locationService = SosLocationService();
  TabController? _tabController;
  int _lastTabIndex = -1;
  Position? _currentPosition;
  StreamSubscription<Position?>? _locationSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController?.addListener(_onTabChanged);
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    // Önce mevcut cached position'ı kontrol et (stream'den önce)
    _currentPosition = _locationService.currentPosition;
    if (_currentPosition != null && mounted) {
      setState(() {});
      debugPrint('📍 [SOS Main] Başlangıç cached konum: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
    }
    
    // Stream'i dinlemeye başla (initialize öncesi)
    // Bu sayede initialize() içinde gönderilen cached position'ı yakalayabiliriz
    _locationSubscription?.cancel(); // Eski subscription'ı iptal et
    _locationSubscription = _locationService.locationStream.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
          debugPrint('📍 [SOS Main] Stream\'den konum güncellendi: ${position?.latitude}, ${position?.longitude}');
        });
      }
    });
    
    // Merkezi servisi başlat (canlı konum takibi başlar)
    await _locationService.initialize();
    
    // Eğer hala konum yoksa, cached position'ı tekrar kontrol et
    if (_currentPosition == null) {
      _currentPosition = _locationService.currentPosition;
      if (_currentPosition != null && mounted) {
        setState(() {});
        debugPrint('📍 [SOS Main] Initialize sonrası cached konum: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
      }
    }
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    // NOT: SosLocationService singleton, dispose edilmemeli
    // Sadece subscription'ı iptal et
    _tabController?.removeListener(_onTabChanged);
    _tabController?.dispose();
    super.dispose();
  }

  @override
  void reassemble() {
    super.reassemble();
    if (_tabController == null) {
      _tabController = TabController(length: 2, vsync: this);
      _tabController?.addListener(_onTabChanged);
    }
    
    // Hot reload sonrası konum servisini yeniden başlat
    // Stream subscription'ı yeniden başlat ve cached position'ı kontrol et
    Future.microtask(() async {
      if (!mounted) return;
      
      // Önce cached position'ı kontrol et
      _currentPosition = _locationService.currentPosition;
      if (_currentPosition != null && mounted) {
        setState(() {});
        debugPrint('📍 [SOS Main] Hot reload: Cached konum geri yüklendi: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
      }
      
      // Stream subscription'ı yeniden başlat (hot reload sonrası kopmuş olabilir)
      _locationSubscription?.cancel();
      _locationSubscription = _locationService.locationStream.listen((position) {
        if (mounted) {
          setState(() {
            _currentPosition = position;
            debugPrint('📍 [SOS Main] Hot reload sonrası konum güncellendi: ${position?.latitude}, ${position?.longitude}');
          });
        }
      });
      
      // Servisi yeniden başlat (cached position'ı stream'e göndermek için)
      await _locationService.initialize();
    });
  }

  void _onTabChanged() {
    if (!mounted || _tabController == null) return;

    // Aynı tab'a tekrar tıklanırsa yükleme yapma
    if (_tabController!.index == _lastTabIndex) return;

    _lastTabIndex = _tabController!.index;

    // Tab değiştiğinde widget'lar kendi initState'lerinde yükleme yapacak
    // Burada sadece tab değişikliğini kaydediyoruz
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS Yardım'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        bottom: _tabController != null
            ? TabBar(
                controller: _tabController!,
                tabs: const [
                  Tab(text: 'Aktif', icon: Icon(Icons.emergency)),
                  Tab(text: 'Geçmiş', icon: Icon(Icons.history)),
                ],
              )
            : null,
      ),
      body: _tabController != null
          ? TabBarView(
              controller: _tabController!,
              children: [
                SosActiveTab(
                  currentPosition: _currentPosition,
                  tabController: _tabController,
                ),
                SosHistoryTab(
                  tabController: _tabController,
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

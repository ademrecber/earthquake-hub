import 'dart:async';
import '../../presentation/bloc/earthquake_bloc.dart';

class RealtimeEarthquakeService {
  Timer? _timer;
  final EarthquakeBloc earthquakeBloc;
  final double minMagnitude;
  bool _isRunning = false;

  RealtimeEarthquakeService({
    required this.earthquakeBloc,
    this.minMagnitude = 2.0,
  });

  // Canlı takibi başlat (30 saniye polling)
  void startRealtimeMonitoring() {
    if (_isRunning) return;

    _isRunning = true;
    // AFAD v2 Canlı Takip Başlatıldı

    // İlk veriyi hemen yükle
    earthquakeBloc.add(LoadAfadV2Realtime(magnitude: minMagnitude));

    // 15 saniyede bir güncelle - daha hızlı gerçek zamanlı
    _timer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (_isRunning) {
        // AFAD v2 Otomatik Güncelleme
        earthquakeBloc.add(LoadAfadV2Realtime(magnitude: minMagnitude));
      }
    });
  }

  // Canlı takibi durdur
  void stopRealtimeMonitoring() {
    _isRunning = false;
    _timer?.cancel();
    _timer = null;
    // AFAD v2 Canlı Takip Durduruldu
  }

  // Manuel güncelleme
  void forceUpdate() {
    // AFAD v2 Manuel Güncelleme
    earthquakeBloc.add(LoadAfadV2Realtime(magnitude: minMagnitude));
  }

  // Servis durumu
  bool get isRunning => _isRunning;

  // Temizlik
  void dispose() {
    stopRealtimeMonitoring();
  }
}

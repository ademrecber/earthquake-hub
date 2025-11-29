import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/sos_call_entity.dart';
import '../../data/services/sos_service.dart';
import '../../sos_injection.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../pages/sos_main_page.dart';
import 'dart:async';

/// SOS harita widget'ı (modüler, dinamik, realtime)
class SosMapWidget extends StatefulWidget {
  final double currentLatitude;
  final double currentLongitude;

  const SosMapWidget({
    super.key,
    required this.currentLatitude,
    required this.currentLongitude,
  });

  @override
  State<SosMapWidget> createState() => _SosMapWidgetState();
}

class _SosMapWidgetState extends State<SosMapWidget> {
  StreamSubscription<List<SosCallEntity>>? _sosCallsSubscription;
  List<SosCallEntity> _sosCalls = [];
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _startRealtimeListener();
  }

  void _startRealtimeListener() {
    final sosService = sosLocator<SosService>();
    _sosCallsSubscription = sosService.watchNearbySosCalls(
      latitude: widget.currentLatitude,
      longitude: widget.currentLongitude,
      radiusKm: 30.0,
    ).listen(
      (sosCalls) {
        if (mounted) {
          setState(() {
            _sosCalls = sosCalls;
          });
        }
      },
      onError: (error) {
        // PERMISSION_DENIED veya diğer hatalar
        debugPrint('⚠️ [SOS] SosMapWidget stream hatası: $error');
        // Hata durumunda boş liste göster (harita kapanır)
        if (mounted) {
          setState(() {
            _sosCalls = [];
          });
        }
      },
      cancelOnError: false, // Hata olsa bile stream devam etsin
    );
  }

  @override
  void dispose() {
    _sosCallsSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Aktif SOS yoksa - harita kapanır
    if (_sosCalls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.map, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Yakında aktif SOS çağrısı yok',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            BlocProvider(
              create: (context) => sosLocator<SosBloc>()
                ..add(LoadActiveSosCall()),
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BlocProvider(
                        create: (context) => sosLocator<SosBloc>()
                          ..add(LoadActiveSosCall()),
                        child: const SosMainPage(),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.sos),
                label: const Text('SOS Çağrısı Gönder'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Marker'ları oluştur (dinamik)
    final markers = <Marker>{};
    for (final sosCall in _sosCalls) {
      // Mesafe hesapla
      final distance = Geolocator.distanceBetween(
        widget.currentLatitude,
        widget.currentLongitude,
        sosCall.location.latitude,
        sosCall.location.longitude,
      ) / 1000; // km

      markers.add(
        Marker(
          markerId: MarkerId(sosCall.id),
          position: LatLng(
            sosCall.location.latitude,
            sosCall.location.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
          infoWindow: InfoWindow(
            title: sosCall.userName,
            snippet: 'Yardım İstiyor • ${distance.toStringAsFixed(1)} km',
          ),
          onTap: () {
            _showHelpDialog(context, sosCall, distance);
          },
        ),
      );
    }

    // Kullanıcı konumu marker'ı
    markers.add(
      Marker(
        markerId: const MarkerId('current_location'),
        position: LatLng(widget.currentLatitude, widget.currentLongitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueBlue,
        ),
        infoWindow: const InfoWindow(
          title: 'Konumunuz',
        ),
      ),
    );

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(widget.currentLatitude, widget.currentLongitude),
            zoom: 12,
          ),
          onMapCreated: (controller) {
            _mapController = controller;
          },
          markers: markers,
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          mapType: MapType.normal,
        ),
        // SOS çağrısı gönder butonu (üstte)
        Positioned(
          top: 16,
          right: 16,
          child: FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BlocProvider(
                    create: (context) => sosLocator<SosBloc>()
                      ..add(LoadActiveSosCall()),
                    child: const SosMainPage(),
                  ),
                ),
              );
            },
            backgroundColor: Colors.red,
            child: const Icon(Icons.sos, color: Colors.white),
          ),
        ),
      ],
    );
  }

  void _showHelpDialog(
    BuildContext context,
    SosCallEntity sosCall,
    double distanceKm,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(sosCall.userName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Yardım İstiyor'),
            const SizedBox(height: 8),
            Text('Mesafe: ${distanceKm.toStringAsFixed(1)} km'),
            if (sosCall.message != null && sosCall.message!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(sosCall.message!),
            ],
            const SizedBox(height: 16),
            Text(
              '${sosCall.helpAcceptedBy.length} kişi yardım ediyor',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Kapat'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<SosBloc>().add(AcceptHelp(sosCall.id));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${sosCall.userName} kişisine yardım ediyorsunuz'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yardım Et'),
          ),
        ],
      ),
    );
  }
}

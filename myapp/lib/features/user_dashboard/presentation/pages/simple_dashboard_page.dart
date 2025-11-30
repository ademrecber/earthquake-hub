import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../emergency_guide/data/services/emergency_guide_service.dart';
import '../../../emergency_guide/domain/entities/emergency_guide_entity.dart';
import '../../../enhanced_distance/domain/entities/nearby_earthquake_entity.dart';
import '../../../safe_areas/presentation/widgets/safe_areas_list_widget.dart';
import '../../../map/presentation/pages/live_earthquake_map_page.dart';
import '../../../multi_location/presentation/pages/location_list_page.dart';
import '../widgets/dashboard_location_section.dart';
import '../widgets/dashboard_emergency_section.dart';
import '../widgets/dashboard_earthquake_section.dart';
import '../widgets/premium_groups_widget.dart';
import '../services/dashboard_location_service.dart';
import '../services/dashboard_earthquake_service.dart';
import '../../../sos/presentation/widgets/dashboard_sos_widget.dart';
import '../../../sos/presentation/bloc/sos_bloc.dart';
import '../../../sos/presentation/bloc/sos_event.dart';
import '../../../sos/sos_injection.dart';

/// Ana Dashboard Sayfası - Modüler ve optimize
class UserDashboardPage extends StatefulWidget {
  const UserDashboardPage({super.key});

  @override
  State<UserDashboardPage> createState() => _UserDashboardPageState();
}

class _UserDashboardPageState extends State<UserDashboardPage> {
  final DashboardLocationService _locationService = DashboardLocationService();
  final DashboardEarthquakeService _earthquakeService =
      DashboardEarthquakeService();

  DashboardLocationData? _locationData;
  List<NearbyEarthquakeEntity> _nearbyEarthquakes = [];
  List<EmergencyGuideEntity> _emergencyGuides = [];
  bool _isLoadingEarthquakes = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeDashboard();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkLocationUpdate();
  }

  Future<void> _initializeDashboard() async {
    await _locationService.importExistingUserLocation();
    await _checkUserLocation();
    _loadEmergencyGuides();
  }

  Future<void> _checkLocationUpdate() async {
    if (await _locationService.checkLocationUpdate()) {
      await _checkUserLocation();
    }
  }

  Future<void> _checkUserLocation() async {
    final locationData = await _locationService.checkUserLocation();
    if (mounted) {
      setState(() {
        _locationData = locationData;
      });

      // Konum varsa yakındaki depremleri yükle
      if (locationData?.hasLocation == true &&
          locationData?.userLat != null &&
          locationData?.userLng != null) {
        // Yakındaki depremleri yükle
        await _loadNearbyEarthquakes(
          locationData!.userLat!,
          locationData.userLng!,
        );
      } else {
        // Konum yoksa yakındaki depremleri temizle
        if (mounted) {
          setState(() {
            _nearbyEarthquakes = [];
            _isLoadingEarthquakes = false;
          });
        }
      }
    }
  }

  void _loadEmergencyGuides() {
    if (!mounted) return;
    setState(() {
      _emergencyGuides = EmergencyGuideService.getEmergencyGuides();
    });
  }

  Future<void> _loadNearbyEarthquakes(double lat, double lng) async {
    if (!mounted) return;
    setState(() => _isLoadingEarthquakes = true);

    try {
      final earthquakes =
          await _earthquakeService.loadNearbyEarthquakes(lat, lng);
      if (mounted) {
        setState(() {
          _nearbyEarthquakes = earthquakes;
          _isLoadingEarthquakes = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingEarthquakes = false);
      }
    }
  }

  void _navigateToLocationManagement() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const LocationListPage(),
      ),
    ).then((_) => _checkUserLocation());
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = _locationData?.hasLocation ?? false;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            children: [
              if (!hasLocation) ...[
                _buildNoLocationView(),
              ] else ...[
                DashboardLocationSection(
                  userAddress: _locationData?.userAddress,
                  userLat: _locationData?.userLat,
                  userLng: _locationData?.userLng,
                  lastUpdated: _locationData?.lastUpdated,
                  onLocationChanged: () async {
                    // Konum değiştiğinde hem konum hem de yakındaki depremleri yeniden yükle
                    await _checkUserLocation();
                    if (_locationData?.userLat != null && _locationData?.userLng != null) {
                      _loadNearbyEarthquakes(
                        _locationData!.userLat!,
                        _locationData!.userLng!,
                      );
                    }
                  },
                  onManageLocations: _navigateToLocationManagement,
                ),
                DashboardEmergencySection(
                  emergencyGuides: _emergencyGuides,
                ),
                BlocProvider(
                  create: (context) => sosLocator<SosBloc>()
                    ..add(LoadActiveSosCall()),
                  child: const DashboardSosWidget(),
                ),
                DashboardEarthquakeSection(
                  nearbyEarthquakes: _nearbyEarthquakes,
                  userLatitude: _locationData?.userLat,
                  userLongitude: _locationData?.userLng,
                  isLoading: _isLoadingEarthquakes,
                ),
                if (_locationData?.userLat != null &&
                    _locationData?.userLng != null)
                  SafeAreasListWidget(
                    latitude: _locationData!.userLat!,
                    longitude: _locationData!.userLng!,
                    radiusKm: 5.0,
                  ),
                const PremiumGroupsWidget(),
                _buildMapSection(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoLocationView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Konum ayarlı değil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'Yakındaki depremleri görebilmek için Ayarlar > Konumlar bölümünden en az bir konum ekleyin.',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _navigateToLocationManagement,
                icon: const Icon(Icons.location_on),
                label: const Text('Konumları Yönet'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMapSection() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: ListTile(
        leading: const Icon(Icons.map, color: Colors.blue),
        title: const Text('🗺️ Canlı Deprem Haritası'),
        subtitle: const Text('Gerçek zamanlı deprem gösterimi'),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LiveEarthquakeMapPage(),
            ),
          );
        },
      ),
    );
  }
}

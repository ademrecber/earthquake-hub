import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../../core/utils/app_localizations.dart';
import '../bloc/map_bloc.dart';
import '../widgets/map_filter_widget.dart';
import '../widgets/fault_lines_widget.dart';
import '../widgets/map_controls_widget.dart';
import '../widgets/map_style_helper.dart';
import '../widgets/earthquake_markers_widget.dart';
import '../widgets/earthquake_details_dialog.dart';
import '../widgets/distance_circles_widget.dart';
import '../widgets/map_state_manager.dart';

class EarthquakeMapPage extends StatefulWidget {
  const EarthquakeMapPage({super.key});

  @override
  State<EarthquakeMapPage> createState() => _EarthquakeMapPageState();
}

class _EarthquakeMapPageState extends State<EarthquakeMapPage> {
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  String? _selectedCountry;
  double? _minMagnitude;
  double? _maxDistance;
  LatLng? _userLocation;

  bool _showDistanceCircles = false;
  bool _showEarthquakeHistory = false;
  MapType _currentMapType = MapType.satellite;
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    _loadMarkers();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    final location = await MapStateManager.getUserLocation();
    if (location != null) {
      setState(() {
        _userLocation = location;
      });
      _updateDistanceCircles();
    }
  }

  void _updateDistanceCircles() {
    setState(() {
      _circles = DistanceCirclesWidget.buildCircles(_userLocation, _showDistanceCircles);
    });
  }

  void _loadMarkers() {
    context.read<MapBloc>().add(LoadEarthquakeMarkers(
      country: _selectedCountry ?? 'turkey', // Varsayılan Türkiye
      minMagnitude: _minMagnitude ?? 2.0, // Varsayılan minimum büyüklük
    ));
  }

  void _updateEarthquakeHistory() {
    if (!_showEarthquakeHistory) {
      setState(() => _polylines.clear());
      return;
    }

    setState(() {
      _polylines = FaultLinesWidget.getTurkeyFaultLines();
    });

    MapStateManager.showFaultLinesMessage(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            final language = state is SettingsLoaded ? state.settings.language : 'tr';
            return Text(AppLocalizations.getText('earthquake_map', language));
          },
        ),
        actions: [
          MapControlsWidget(
            showDistanceCircles: _showDistanceCircles,
            showEarthquakeHistory: _showEarthquakeHistory,
            currentMapType: _currentMapType,
            onDistanceCirclesToggle: () {
              setState(() => _showDistanceCircles = !_showDistanceCircles);
              _updateDistanceCircles();
            },
            onEarthquakeHistoryToggle: () {
              setState(() => _showEarthquakeHistory = !_showEarthquakeHistory);
              _updateEarthquakeHistory();
            },
            onMapTypeChanged: (MapType type) {
              setState(() {
                _currentMapType = type;
              });
            },
            onFilterPressed: _showFilterDialog,
          ),
        ],
      ),
      body: BlocListener<MapBloc, MapState>(
        listener: (context, state) {
          if (state is MapLoaded) {
            _updateMarkers(state.markers);
          } else if (state is MapError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        child: BlocBuilder<MapBloc, MapState>(
          builder: (context, state) {
            if (state is MapLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            
            return GoogleMap(
              onMapCreated: (_) {},
              initialCameraPosition: const CameraPosition(
                target: LatLng(39.9334, 32.8597),
                zoom: 6.0,
              ),
              markers: _markers,
              circles: _showDistanceCircles ? _circles : {},
              polylines: _showEarthquakeHistory ? _polylines : {},
              style: MapStyleHelper.getMapStyle(_currentMapType),
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              mapType: _currentMapType,
              compassEnabled: false,
              rotateGesturesEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true,
              tiltGesturesEnabled: false,
              buildingsEnabled: false,
              trafficEnabled: false,
              zoomControlsEnabled: true,
              mapToolbarEnabled: false,
              indoorViewEnabled: false,
              liteModeEnabled: false,
              // PERFORMANCE: Optimize rendering
              minMaxZoomPreference: const MinMaxZoomPreference(3.0, 18.0),
              cameraTargetBounds: CameraTargetBounds.unbounded,
            );
          },
        ),
      ),
    );
  }

  void _updateMarkers(markers) {
    // PERFORMANCE: Debounce marker updates to prevent excessive rebuilds
    if (!mounted) return;
    
    // Use SchedulerBinding to batch updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _markers = EarthquakeMarkersWidget.buildMarkers(markers, _showEarthquakeDetails);
      });
    });
  }

  void _showEarthquakeDetails(dynamic earthquake) {
    EarthquakeDetailsDialog.show(context, earthquake, _showEarthquakeHistory);
  }



  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => MapFilterWidget(
        selectedCountry: _selectedCountry,
        minMagnitude: _minMagnitude,
        maxDistance: _maxDistance,
        onApplyFilter: (country, magnitude, distance) {
          setState(() {
            _selectedCountry = country;
            _minMagnitude = magnitude;
            _maxDistance = distance;
          });
          _loadMarkers();
        },
      ),
    );
  }
}
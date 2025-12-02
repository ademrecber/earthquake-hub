import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../widgets/sos_active_tab.dart';
import '../widgets/sos_history_tab.dart';
import '../services/sos_location_service.dart';

/// Ana SOS sayfası - Minimal ve modüler
class SosMainPage extends StatefulWidget {
  final bool autoStart;
  final String? defaultMessage;

  const SosMainPage({
    super.key,
    this.autoStart = false,
    this.defaultMessage,
  });

  @override
  State<SosMainPage> createState() => _SosMainPageState();
}

class _SosMainPageState extends State<SosMainPage>
    with SingleTickerProviderStateMixin {
  final SosLocationService _locationService = SosLocationService();
  late TabController _tabController;
  int _lastTabIndex = -1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    // Merkezi servisi başlat (canlı konum takibi başlar)
    await _locationService.initialize();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted) return;
    if (_tabController.index == _lastTabIndex) return;
    _lastTabIndex = _tabController.index;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS Yardım'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Aktif', icon: Icon(Icons.emergency)),
            Tab(text: 'Geçmiş', icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: StreamBuilder<Position?>(
        stream: _locationService.locationStream,
        initialData: _locationService.currentPosition,
        builder: (context, snapshot) {
          final position = snapshot.data;
          
          return TabBarView(
            controller: _tabController,
            children: [
              SosActiveTab(
                currentPosition: position,
                tabController: _tabController,
                autoStart: widget.autoStart,
                defaultMessage: widget.defaultMessage,
              ),
              SosHistoryTab(
                tabController: _tabController,
              ),
            ],
          );
        },
      ),
    );
  }
}

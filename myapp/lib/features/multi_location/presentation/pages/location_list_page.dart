import 'package:flutter/material.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../domain/entities/saved_location.dart';
import '../../data/services/multi_location_service.dart';
import '../../data/repositories/multi_location_repository_impl.dart';
import '../widgets/location_card.dart';
import 'add_location_page.dart';
import '../../../premium/presentation/pages/premium_page.dart';
import '../../../../core/premium/premium_manager.dart';

class LocationListPage extends StatefulWidget {
  const LocationListPage({super.key});

  @override
  State<LocationListPage> createState() => _LocationListPageState();
}

class _LocationListPageState extends State<LocationListPage> {
  late final MultiLocationService _service;
  List<SavedLocation> _locations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _service = MultiLocationService(MultiLocationRepositoryImpl());
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() => _isLoading = true);
    try {
      final locations = await _service.getAllLocations();
      setState(() {
        _locations = locations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Konumlar yüklenemedi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.translate('my_locations', 'tr')),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _locations.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadLocations,
                  child: Column(
                    children: [
                      StreamBuilder<bool>(
                        stream: PremiumManager.instance.statusStream,
                        initialData: PremiumManager.instance.isPremium,
                        builder: (context, snapshot) {
                          final isPremium = snapshot.data ?? false;
                          if (!isPremium && _locations.length >= 2) {
                            return _buildLocationLimitWarning();
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _locations.length,
                          itemBuilder: (context, index) {
                            final location = _locations[index];

                            return LocationCard(
                              location: location,
                              isActive: location.isActive, // Use location's own isActive field
                              onTap: () => _showLocationDetails(location),
                              onEdit: () => _editLocation(location),
                              onDelete: () => _deleteLocation(location.id, location.name),
                              onToggleActive: () => _toggleLocationActive(location.id),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
      floatingActionButton: StreamBuilder<bool>(
        stream: PremiumManager.instance.statusStream,
        initialData: PremiumManager.instance.isPremium,
        builder: (context, snapshot) {
          final isPremium = snapshot.data ?? false;
          if (!isPremium && _locations.length >= 2) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton(
            onPressed: _addNewLocation,
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_off,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.translate('no_locations_saved', 'tr'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.translate('add_your_first_location', 'tr'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _locations.length >= 2 ? null : _addNewLocation,
            icon: const Icon(Icons.add),
            label: Text(AppLocalizations.translate('add_location', 'tr')),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationLimitWarning() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ücretsiz Sınır: 2/2 Konum',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.orange[700],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sınırsız konum eklemek için Premium\'a yükseltiniz.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange[600],
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _navigateToPremium(),
            child: const Text('Yükselt'),
          ),
        ],
      ),
    );
  }

  void _addNewLocation() async {
    // Premium kontrolü
    final canAdd = await _service.canAddMoreLocations();
    if (!canAdd) {
      _showPremiumUpgradeDialog();
      return;
    }
    
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddLocationPage(),
      ),
    );
    _loadLocations();
  }

  void _editLocation(location) async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddLocationPage(locationToEdit: location),
      ),
    );
    _loadLocations();
  }

  void _deleteLocation(String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.translate('delete_location', 'tr')),
        content: Text(
          AppLocalizations.translate('delete_location_confirmation', 'tr')
              .replaceAll('{name}', name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.translate('cancel', 'tr')),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              navigator.pop();
              try {
                await _service.deleteLocation(id);
                _loadLocations();
                if (mounted) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Konum silindi'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Konum silinemedi: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(AppLocalizations.translate('delete', 'tr')),
          ),
        ],
      ),
    );
  }

  void _toggleLocationActive(String id) async {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.toggleLocationActive(id);
      _loadLocations();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Konum durumu değiştirilemedi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }



  void _showLocationDetails(location) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(location.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getTypeIcon(location.type),
                  size: 16,
                  color: _getTypeColor(location.type),
                ),
                const SizedBox(width: 8),
                Text(location.type.displayName),
              ],
            ),
            const SizedBox(height: 8),
            Text('${AppLocalizations.translate('coordinates', 'tr')}: ${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}'),
            const SizedBox(height: 8),
            Text('${AppLocalizations.translate('status', 'tr')}: ${location.isActive ? AppLocalizations.translate('active', 'tr') : AppLocalizations.translate('inactive', 'tr')}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.translate('close', 'tr')),
          ),
        ],
      ),
    );
  }

  IconData _getTypeIcon(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Icons.home;
      case LocationType.work:
        return Icons.work;
      case LocationType.family:
        return Icons.family_restroom;
      case LocationType.custom:
        return Icons.place;
    }
  }

  Color _getTypeColor(LocationType type) {
    switch (type) {
      case LocationType.home:
        return Colors.blue;
      case LocationType.work:
        return Colors.orange;
      case LocationType.family:
        return Colors.green;
      case LocationType.custom:
        return Colors.purple;
    }
  }

  void _showPremiumUpgradeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('📎 Premium Özellik'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: 64, color: Colors.amber),
            SizedBox(height: 16),
            Text(
              'Ücretsiz kullanıcılar en fazla 2 konum ekleyebilir.',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Premium ile sınırsız konum ekleyin!',
              style: TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _navigateToPremium();
            },
            child: const Text('Premium\'a Yükselt'),
          ),
        ],
      ),
    );
  }

  void _navigateToPremium() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PremiumPage(),
      ),
    );
  }
}
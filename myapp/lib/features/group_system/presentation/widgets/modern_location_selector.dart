import 'package:flutter/material.dart';
import '../../../multi_location/domain/entities/saved_location.dart';
import '../../group_system_injection.dart';
import '../../data/services/group_location_service.dart';

/// Modern Location Selector - Grup için konum seçimi widget'ı
/// PROJECT_PLAN.md: Premium Features - Grup Konum Seçimi
class ModernLocationSelector extends StatefulWidget {
  final String groupId;
  final String memberId;
  final String? currentLocationId;
  final Function(String?) onLocationSelected;

  const ModernLocationSelector({
    super.key,
    required this.groupId,
    required this.memberId,
    required this.currentLocationId,
    required this.onLocationSelected,
  });

  @override
  State<ModernLocationSelector> createState() => _ModernLocationSelectorState();
}

class _ModernLocationSelectorState extends State<ModernLocationSelector> {
  List<SavedLocation> _locations = [];
  bool _isLoading = true;
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    _selectedLocationId = widget.currentLocationId;
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() => _isLoading = true);
    
    try {
      final locationService = groupSystemLocator<GroupLocationService>();
      final locations = await locationService.getAvailableLocationsForSelection(
        userId: widget.memberId,
      );
      
      setState(() {
        _locations = locations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectLocation(String? locationId) async {
    setState(() => _selectedLocationId = locationId);
    
    try {
      final locationService = groupSystemLocator<GroupLocationService>();
      
      if (locationId == null) {
        await locationService.removeGroupLocation(
          groupId: widget.groupId,
          memberId: widget.memberId,
        );
      } else {
        await locationService.setGroupLocation(
          groupId: widget.groupId,
          memberId: widget.memberId,
          locationId: locationId,
        );
      }
      
      widget.onLocationSelected(locationId);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              locationId == null 
                  ? 'Konum seçimi kaldırıldı' 
                  : 'Konum seçildi',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.location_on, color: Colors.blue.shade600),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grup İçin Konum Seç',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Bu konum grup deprem bildirimleri için kullanılacak',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Loading
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_locations.isEmpty)
            // Empty state
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.location_off, size: 48, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    Text(
                      'Kayıtlı konum bulunamadı',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Önce konum eklemelisiniz',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            // Location list
            Column(
              children: [
                // Remove selection option
                _buildLocationOption(
                  context,
                  null,
                  'Konum seçimi yok',
                  'Grup bildirimleri için konum kullanılmayacak',
                  Icons.location_off,
                  Colors.grey,
                ),
                const SizedBox(height: 12),
                
                // Location options
                ..._locations.map((location) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildLocationOption(
                    context,
                    location.id,
                    location.name,
                    '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
                    Icons.location_on,
                    Colors.blue,
                  ),
                )),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLocationOption(
    BuildContext context,
    String? locationId,
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedLocationId == locationId;
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () => _selectLocation(locationId),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? color.withValues(alpha: 0.1) 
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected 
                    ? color.withValues(alpha: 0.2) 
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? color : Colors.grey.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isSelected ? color : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: color,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}


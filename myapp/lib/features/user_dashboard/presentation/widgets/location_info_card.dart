import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';

class LocationInfoCard extends StatefulWidget {
  final String? userAddress;
  final double? userLat;
  final double? userLng;
  final DateTime? lastUpdated;
  final VoidCallback onChangeLocation;
  final VoidCallback onManageLocations;

  const LocationInfoCard({
    super.key,
    required this.userAddress,
    required this.userLat,
    required this.userLng,
    required this.lastUpdated,
    required this.onChangeLocation,
    required this.onManageLocations,
  });

  @override
  State<LocationInfoCard> createState() => _LocationInfoCardState();
}

class _LocationInfoCardState extends State<LocationInfoCard> {
  String? _detailedAddress;

  @override
  void initState() {
    super.initState();
    if (widget.userLat != null && widget.userLng != null) {
      _loadDetailedAddress();
    }
  }

  @override
  void didUpdateWidget(LocationInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.userLat != oldWidget.userLat || 
         widget.userLng != oldWidget.userLng) &&
        widget.userLat != null && widget.userLng != null) {
      _loadDetailedAddress();
    }
  }

  Future<void> _loadDetailedAddress() async {
    if (widget.userLat == null || widget.userLng == null) return;
    
    try {
      final placemarks = await placemarkFromCoordinates(
        widget.userLat!,
        widget.userLng!,
      ).timeout(const Duration(seconds: 5));

      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks.first;
        // Sokak, mahalle, ilçe, şehir bilgilerini birleştir
        final parts = <String>[];
        if (place.street != null && place.street!.isNotEmpty) {
          parts.add(place.street!);
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          parts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          parts.add(place.locality!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          parts.add(place.administrativeArea!);
        }
        
        if (mounted) {
          setState(() {
            _detailedAddress = parts.isNotEmpty ? parts.join(', ') : null;
          });
        }
      }
    } catch (e) {
      // Geocoding hatası - sessizce ignore et
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          // Konum ikonu
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.location_on,
              color: Colors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // Adres ve koordinat bilgisi
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Detaylı adres veya kullanıcı adresi
                Text(
                  _detailedAddress ?? widget.userAddress ?? 'Konum bilgisi yok',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.userLat != null && widget.userLng != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${widget.userLat!.toStringAsFixed(4)}, ${widget.userLng!.toStringAsFixed(4)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Menü butonu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18),
            iconSize: 18,
            onSelected: (value) {
              if (value == 'change') {
                widget.onChangeLocation();
              } else if (value == 'manage') {
                widget.onManageLocations();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'change',
                child: Row(
                  children: [
                    Icon(Icons.edit_location, size: 16),
                    SizedBox(width: 8),
                    Text('Konumu Değiştir'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'manage',
                child: Row(
                  children: [
                    Icon(Icons.manage_accounts, size: 16),
                    SizedBox(width: 8),
                    Text('Konumları Yönet'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../../../multi_location/presentation/widgets/location_quick_switcher.dart';
import '../../../permissions/presentation/widgets/permission_status_card.dart';
import '../../../permissions/presentation/pages/permissions_page.dart';
import 'location_info_card.dart';

/// Dashboard konum bölümü widget'ı
class DashboardLocationSection extends StatelessWidget {
  final String? userAddress;
  final double? userLat;
  final double? userLng;
  final DateTime? lastUpdated;
  final VoidCallback onLocationChanged;
  final VoidCallback onManageLocations;

  const DashboardLocationSection({
    super.key,
    required this.userAddress,
    required this.userLat,
    required this.userLng,
    required this.lastUpdated,
    required this.onLocationChanged,
    required this.onManageLocations,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LocationQuickSwitcher(onLocationChanged: onLocationChanged),
              const Divider(height: 1),
              LocationInfoCard(
                userAddress: userAddress,
                userLat: userLat,
                userLng: userLng,
                lastUpdated: lastUpdated,
                onChangeLocation: onManageLocations,
                onManageLocations: onManageLocations,
              ),
            ],
          ),
        ),
        PermissionStatusCard(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PermissionsPage(),
              ),
            );
          },
        ),
      ],
    );
  }
}


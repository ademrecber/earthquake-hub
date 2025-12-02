import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../nearby_sos_detail_card.dart';
import '../../bloc/sos_state.dart';
import '../../../domain/entities/sos_call_entity.dart';

/// Yakındaki SOS bölümü widget'ı
class NearbySosSection extends StatelessWidget {
  final SosState state;
  final Position? currentPosition;

  const NearbySosSection({
    super.key,
    required this.state,
    required this.currentPosition,
  });

  @override
  Widget build(BuildContext context) {
    // Başlık
    if (state is SosNearbyCallsLoaded || 
        state is SosActiveCallWithNearbyLoaded ||
        state is SosNearbyCallsUpdated) {
      return SliverList(
        delegate: SliverChildListDelegate([
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'Yakındaki SOS\'lar',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          ..._buildNearbySosList(context),
        ]),
      );
    }

    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }

  List<Widget> _buildNearbySosList(BuildContext context) {
    List<SosCallEntity> nearbyCalls = [];

    if (state is SosNearbyCallsLoaded) {
      nearbyCalls = (state as SosNearbyCallsLoaded).sosCalls;
    } else if (state is SosActiveCallWithNearbyLoaded) {
      nearbyCalls = (state as SosActiveCallWithNearbyLoaded).nearbySosCalls;
    } else if (state is SosNearbyCallsUpdated) {
      nearbyCalls = (state as SosNearbyCallsUpdated).sosCalls;
    }

    return nearbyCalls.map((sosCall) {
      return NearbySosDetailCard(
        sosCall: sosCall,
        userLatitude: currentPosition?.latitude,
        userLongitude: currentPosition?.longitude,
        onHelpOffer: () => _handleHelpOffer(context, sosCall.id),
      );
    }).toList();
  }

  void _handleHelpOffer(BuildContext context, String callId) {
    // TODO: Yardım teklifi gönderme işlemi
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Yardım teklifi gönderildi'),
        backgroundColor: Colors.green,
      ),
    );
  }
}


import 'package:flutter/material.dart';
import '../active_sos_widget.dart';
import '../../bloc/sos_state.dart';

/// Aktif SOS bölümü widget'ı
class ActiveSosSection extends StatelessWidget {
  final SosState state;

  const ActiveSosSection({
    super.key,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    if (state is SosActiveCallLoaded) {
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Etkin SOS\'larım',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ActiveSosWidget(sosCall: (state as SosActiveCallLoaded).sosCall),
            ),
          ],
        ),
      );
    }

    if (state is SosActiveCallWithNearbyLoaded) {
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Etkin SOS\'larım',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ActiveSosWidget(
                sosCall: (state as SosActiveCallWithNearbyLoaded).activeSosCall,
              ),
            ),
          ],
        ),
      );
    }

    return const SliverToBoxAdapter(child: SizedBox.shrink());
  }
}


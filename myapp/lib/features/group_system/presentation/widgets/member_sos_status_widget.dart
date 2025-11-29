import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../sos/presentation/bloc/sos_bloc.dart';
import '../../../sos/presentation/bloc/sos_event.dart';
import '../../../sos/presentation/bloc/sos_state.dart';
import '../../../sos/sos_injection.dart';
import '../../../sos/domain/entities/sos_call_entity.dart';

/// Grup üyesinin SOS durumunu gösteren widget
class MemberSosStatusWidget extends StatelessWidget {
  final String memberId;
  final String memberName;

  const MemberSosStatusWidget({
    super.key,
    required this.memberId,
    required this.memberName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sosLocator<SosBloc>()
        ..add(LoadActiveSosCallForUser(memberId)),
      child: BlocBuilder<SosBloc, SosState>(
        builder: (context, state) {
          if (state is SosActiveCallLoaded) {
            final sosCall = state.sosCall;
            return _buildSosActive(context, sosCall);
          }

          if (state is SosNoActiveCall) {
            return const SizedBox.shrink();
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildSosActive(BuildContext context, SosCallEntity sosCall) {
    final helpCount = sosCall.helpAcceptedBy.length;
    final confirmedCount = sosCall.helpConfirmedBy.length;
    final statusText = _getStatusText(sosCall);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sos, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$memberName yardım istiyor',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildStatChip(
                icon: Icons.people,
                label: 'Yardım Edenler',
                count: helpCount,
              ),
              const SizedBox(width: 8),
              _buildStatChip(
                icon: Icons.check_circle,
                label: 'Onaylayanlar',
                count: confirmedCount,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    required int count,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(SosCallEntity sosCall) {
    final now = DateTime.now();
    final createdAt = sosCall.createdAt;
    final duration = now.difference(createdAt);

    if (sosCall.status == SosStatus.cancelled) {
      return 'İptal edildi';
    }

    if (sosCall.status == SosStatus.completed) {
      return 'Yardım alındı';
    }

    if (duration.inMinutes < 5) {
      return 'Az önce';
    } else if (duration.inMinutes < 60) {
      return '${duration.inMinutes} dakika önce';
    } else {
      return '${duration.inHours} saat önce';
    }
  }
}


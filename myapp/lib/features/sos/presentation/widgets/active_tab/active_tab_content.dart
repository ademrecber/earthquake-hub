import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../sos_call_form_widget.dart';
import '../../bloc/sos_bloc.dart';
import '../../bloc/sos_state.dart';
import 'active_sos_section.dart';
import 'nearby_sos_section.dart';
import 'empty_state_section.dart';
import 'send_sos_button.dart';

/// Aktif tab içerik widget'ı - Tüm içeriği yönetir
class ActiveTabContent extends StatelessWidget {
  final SosState state;
  final Position? currentPosition;

  const ActiveTabContent({
    super.key,
    required this.state,
    required this.currentPosition,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              ActiveSosSection(state: state),
              NearbySosSection(
                state: state,
                currentPosition: currentPosition,
              ),
              EmptyStateSection(
                state: state,
                currentPosition: currentPosition,
              ),
            ],
          ),
        ),
        SendSosButton(
          state: state,
          currentPosition: currentPosition,
          onShowForm: () => _showSosFormDialog(context),
        ),
      ],
    );
  }

  void _showSosFormDialog(BuildContext context) {
    if (currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konum alınamadı. Lütfen konum iznini kontrol edin.'),
        ),
      );
      return;
    }

    // SosBloc'u context'ten al (showModalBottomSheet'ten önce)
    final sosBloc = context.read<SosBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) => BlocProvider.value(
        value: sosBloc,
        child: const SosCallFormWidget(),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
class ActiveTabContent extends StatefulWidget {
  final SosState state;
  final Position? currentPosition;
  final bool autoStart;
  final String? defaultMessage;

  const ActiveTabContent({
    super.key,
    required this.state,
    required this.currentPosition,
    this.autoStart = false,
    this.defaultMessage,
  });

  @override
  State<ActiveTabContent> createState() => _ActiveTabContentState();
}

class _ActiveTabContentState extends State<ActiveTabContent> {
  bool _autoStartTriggered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAutoStart();
    });
  }

  @override
  void didUpdateWidget(ActiveTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Pozisyon geldiğinde otomatik başlatmayı tekrar dene
    if (widget.currentPosition != null && oldWidget.currentPosition == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAutoStart();
      });
    }
  }

  void _checkAutoStart() {
    if (widget.autoStart &&
        !_autoStartTriggered &&
        widget.currentPosition != null) {
      _autoStartTriggered = true;
      _showSosFormDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              ActiveSosSection(state: widget.state),
              NearbySosSection(
                state: widget.state,
                currentPosition: widget.currentPosition,
              ),
              EmptyStateSection(
                state: widget.state,
                currentPosition: widget.currentPosition,
              ),
            ],
          ),
        ),
        SendSosButton(
          state: widget.state,
          currentPosition: widget.currentPosition,
          onShowForm: () => _showSosFormDialog(context),
        ),
      ],
    );
  }

  void _showSosFormDialog(BuildContext context) {
    if (!mounted) return;
    
    if (widget.currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Konum alınamadı. Lütfen konum iznini kontrol edin.'),
        ),
      );
      return;
    }

    // Context valid mi kontrol et
    try {
    try {
      // SosBloc'u context'ten al (showModalBottomSheet'ten önce)
      final sosBloc = context.read<SosBloc>();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (dialogContext) => BlocProvider.value(
          value: sosBloc,
          child: SosCallFormWidget(
            defaultMessage: widget.defaultMessage, // Mesajı ilet
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ SOS form açma hatası: $e');
      }
    }
  } catch (e) {
      if (kDebugMode) {
        print('❌ SOS form açma hatası: $e');
      }
    }
  }
}

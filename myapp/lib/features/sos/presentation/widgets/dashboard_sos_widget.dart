import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../bloc/sos_state.dart';
import '../pages/sos_main_page.dart';
import '../../sos_injection.dart';

/// Dashboard SOS widget'ı (kırmızı, SOS işaretli)
class DashboardSosWidget extends StatelessWidget {
  const DashboardSosWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<SosBloc, SosState>(
      builder: (context, state) {
        final hasActiveCall = state is SosActiveCallLoaded;

        // Tema uyumlu renkler
        final cardColor = isDark
            ? Colors.red.shade900.withValues(alpha: 0.3)
            : Colors.red.shade50;
        final textColor = isDark ? Colors.red.shade300 : Colors.red.shade700;
        final subtitleColor =
            isDark ? Colors.grey.shade400 : Colors.grey.shade600;
        final iconColor = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

        return Card(
          color: cardColor,
          margin: const EdgeInsets.all(16),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => BlocProvider(
                    create: (context) =>
                        sosLocator<SosBloc>()..add(LoadActiveSosCall()),
                    child: const SosMainPage(),
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // SOS İkonu
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.sos,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // İçerik
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasActiveCall
                              ? 'Aktif SOS Çağrınız Var'
                              : 'SOS Yardım Çağrısı',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hasActiveCall
                              ? 'Yardım çağrınızı görüntüleyin'
                              : 'Acil durumlarda yardım isteyin',
                          style: TextStyle(
                            fontSize: 14,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Ok ikonu
                  Icon(
                    Icons.arrow_forward_ios,
                    color: iconColor,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

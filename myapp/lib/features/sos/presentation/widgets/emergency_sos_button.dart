import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../pages/sos_main_page.dart';
import '../../sos_injection.dart';

/// Modüler acil durum SOS butonu
/// Deprem bildirimi ve diğer modüllerde kullanılabilir
/// CRITICAL: Konum parametreleri kaldırıldı - konum sadece izin verildiğinde alınacak
class EmergencySosButton extends StatefulWidget {
  const EmergencySosButton({super.key});

  @override
  State<EmergencySosButton> createState() => _EmergencySosButtonState();
}

class _EmergencySosButtonState extends State<EmergencySosButton> {
  void _navigateToSos() {
    // CRITICAL: İzin istenmeden konum alınmamalı!
    // Konum sadece kullanıcı SOS göndermek istediğinde alınacak
    // Bu yüzden direkt SOS sayfasına yönlendir, orada izin istenecek
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BlocProvider(
          create: (context) => sosLocator<SosBloc>()
            ..add(LoadActiveSosCall()),
          child: const SosMainPage(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _navigateToSos,
      icon: const Icon(Icons.sos, color: Colors.white),
      label: const Text(
        'ACİL DURUM',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}


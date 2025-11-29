import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/sos_call_entity.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';

/// Aktif SOS çağrısı widget'ı
class ActiveSosWidget extends StatelessWidget {
  final SosCallEntity sosCall;

  const ActiveSosWidget({
    super.key,
    required this.sosCall,
  });

  @override
  Widget build(BuildContext context) {
    final helpAcceptedCount = sosCall.helpAcceptedBy.length;
    final helpConfirmedCount = sosCall.helpConfirmedBy.length;
    final duration = DateTime.now().difference(sosCall.createdAt);
    final durationMinutes = duration.inMinutes;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Durum kartı
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.sos, size: 64, color: Colors.red),
                  const SizedBox(height: 8),
                  Text(
                    sosCall.status.displayName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$durationMinutes dakika önce gönderildi',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Yardım istatistikleri
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem(
                        'Yardım Edenler',
                        helpAcceptedCount.toString(),
                        Icons.people,
                      ),
                      _buildStatItem(
                        'Onaylayanlar',
                        helpConfirmedCount.toString(),
                        Icons.check_circle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Konum bilgisi
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on, color: Colors.red),
              title: const Text('Konum'),
              subtitle: Text(
                '${sosCall.location.latitude.toStringAsFixed(4)}, '
                '${sosCall.location.longitude.toStringAsFixed(4)}',
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Mesaj (varsa)
          if (sosCall.message != null && sosCall.message!.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.message),
                title: const Text('Mesaj'),
                subtitle: Text(sosCall.message!),
              ),
            ),

          const SizedBox(height: 24),

          // İptal butonu
          ElevatedButton.icon(
            onPressed: () {
              // Bloc'u context'ten al ve dialog'a geçir
              final sosBloc = context.read<SosBloc>();
              showDialog(
                context: context,
                builder: (dialogContext) => BlocProvider.value(
                  value: sosBloc,
                  child: AlertDialog(
                    title: const Text('SOS Çağrısını İptal Et'),
                    content: const Text(
                      'SOS çağrınızı iptal etmek istediğinize emin misiniz?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Hayır'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          // BlocProvider.value ile geçirilen bloc'u kullan
                          sosBloc.add(CancelSosCall(sosCall.id));
                        },
                        child: const Text('Evet, İptal Et'),
                      ),
                    ],
                  ),
                ),
              );
            },
            icon: const Icon(Icons.cancel),
            label: const Text('SOS Çağrısını İptal Et'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Colors.red),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}


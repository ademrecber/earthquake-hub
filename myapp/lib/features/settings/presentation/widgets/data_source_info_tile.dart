import 'package:flutter/material.dart';
import '../../../earthquake_alert/data/services/alert_subscription_sync_service.dart';
import 'settings_tile.dart';

/// Veri kaynağı bilgisini gösteren widget (Sadece görüntüleme, müdahale yok)
class DataSourceInfoTile extends StatelessWidget {
  const DataSourceInfoTile({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: AlertSubscriptionSyncService.getCurrentDataSource(),
      builder: (context, snapshot) {
        final dataSource = snapshot.data ?? 'Yükleniyor...';
        return SettingsTile(
          title: 'Veri Kaynağı',
          subtitle: _getDataSourceDisplayName(dataSource),
          icon: Icons.cloud_download,
          iconColor: Colors.blue,
          trailing: null, // Müdahale yok, sadece görüntüleme
          onTap: null, // Tıklanamaz
        );
      },
    );
  }

  /// Veri kaynağı görünen adını döndür
  String _getDataSourceDisplayName(String source) {
    switch (source) {
      case 'AFAD':
        return 'AFAD (Türkiye)';
      case 'USGS':
        return 'USGS (Global)';
      case 'EMSC':
        return 'EMSC (Avrupa)';
      default:
        return 'Otomatik Seçim';
    }
  }
}


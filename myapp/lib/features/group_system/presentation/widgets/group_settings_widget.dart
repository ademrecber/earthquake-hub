import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../utils/group_admin_helper.dart';

/// Group Settings Widget - Grup ayarları modülü
/// Modüler yapı: Bağımsız, kendi state'ini yöneten widget
class GroupSettingsWidget extends StatefulWidget {
  final FamilyGroup group;

  const GroupSettingsWidget({
    super.key,
    required this.group,
  });

  @override
  State<GroupSettingsWidget> createState() => _GroupSettingsWidgetState();
}

class _GroupSettingsWidgetState extends State<GroupSettingsWidget> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late double _minMagnitude;
  late double _maxDistanceKm;
  late bool _earthquakeAlertsEnabled;
  late bool _locationSharingEnabled;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _descriptionController = TextEditingController(text: widget.group.description);
    _minMagnitude = widget.group.settings.minMagnitude;
    _maxDistanceKm = widget.group.settings.maxDistanceKm;
    _earthquakeAlertsEnabled = widget.group.settings.earthquakeAlertsEnabled;
    _locationSharingEnabled = widget.group.settings.locationSharingEnabled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final updatedSettings = GroupSettings(
        locationSharingEnabled: _locationSharingEnabled,
        earthquakeAlertsEnabled: _earthquakeAlertsEnabled,
        autoSafetyCheck: widget.group.settings.autoSafetyCheck,
        safetyCheckIntervalMinutes: widget.group.settings.safetyCheckIntervalMinutes,
        alertRadius: widget.group.settings.alertRadius,
        minMagnitude: _minMagnitude,
        maxDistanceKm: _maxDistanceKm,
      );

      // Grup ayarlarını güncelle
      context.read<GroupBloc>().add(
        UpdateGroupSettings(
          groupId: widget.group.id,
          settings: updatedSettings,
          adminId: widget.group.adminId,
        ),
      );

      // Grup bilgilerini güncelle (ad ve açıklama)
      if (_nameController.text != widget.group.name ||
          _descriptionController.text != widget.group.description) {
        context.read<GroupBloc>().add(
          UpdateGroupInfo(
            groupId: widget.group.id,
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            adminId: widget.group.adminId,
          ),
        );
      }

      // BlocListener ile başarı/hata durumları dinleniyor
      // Burada sadece loading state'i kaldır
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Merkezi admin kontrolü - Sadece admin ayarları değiştirebilir
    if (!GroupAdminHelper.canAccessAdminFeatures(widget.group)) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 64, color: colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Bu özelliğe erişim yetkiniz yok',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Sadece grup yöneticisi ayarları değiştirebilir',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return BlocListener<GroupBloc, GroupState>(
      listener: (context, state) {
        if (state is GroupSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          // Başarılı kayıt sonrası modal'ı kapat
          // Grup silme durumunda grup listesine geri dön
          if (mounted) {
            Navigator.pop(context);
            // Eğer grup silindi ise, bir önceki sayfaya da geri dön (grup detay sayfasından)
            if (state.message.contains('silindi')) {
              Navigator.pop(context);
            }
          }
        } else if (state is GroupError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
      child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Grup Bilgileri
          _buildSectionTitle('Grup Bilgileri', Icons.info_outline, colorScheme),
          const SizedBox(height: 12),
          _buildGroupInfoCard(theme, colorScheme),
          const SizedBox(height: 24),

          // Deprem Kriterleri
          _buildSectionTitle('Deprem Kriterleri', Icons.warning_amber, colorScheme),
          const SizedBox(height: 12),
          _buildEarthquakeCriteriaCard(theme, colorScheme),
          const SizedBox(height: 24),

          // Bildirim Ayarları
          _buildSectionTitle('Bildirim Ayarları', Icons.notifications, colorScheme),
          const SizedBox(height: 12),
          _buildNotificationSettingsCard(theme, colorScheme),
          const SizedBox(height: 24),

          // Kaydet Butonu
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveSettings,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Kaydediliyor...' : 'Ayarları Kaydet'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Grup Silme Bölümü
          _buildSectionTitle('Tehlikeli İşlemler', Icons.warning, colorScheme),
          const SizedBox(height: 12),
          _buildDeleteGroupButton(theme, colorScheme),
        ],
      ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildGroupInfoCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Grup Adı',
                prefixIcon: const Icon(Icons.group),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Açıklama',
                prefixIcon: const Icon(Icons.description),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEarthquakeCriteriaCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Minimum Büyüklük
            Text(
              'Minimum Deprem Büyüklüğü: M${_minMagnitude.toStringAsFixed(1)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Slider(
              value: _minMagnitude,
              min: 2.0,
              max: 7.0,
              divisions: 50,
              label: 'M${_minMagnitude.toStringAsFixed(1)}',
              onChanged: (value) {
                setState(() => _minMagnitude = value);
              },
            ),
            const SizedBox(height: 24),
            // Maksimum Mesafe
            Text(
              'Maksimum Mesafe: ${_maxDistanceKm.toStringAsFixed(0)} km',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Slider(
              value: _maxDistanceKm,
              min: 10.0,
              max: 500.0,
              divisions: 49,
              label: '${_maxDistanceKm.toStringAsFixed(0)} km',
              onChanged: (value) {
                setState(() => _maxDistanceKm = value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationSettingsCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Deprem Bildirimleri'),
              subtitle: const Text('Grup kriterlerine uygun depremlerde bildirim al'),
              value: _earthquakeAlertsEnabled,
              onChanged: (value) {
                setState(() => _earthquakeAlertsEnabled = value);
              },
              secondary: Icon(
                _earthquakeAlertsEnabled
                    ? Icons.notifications_active
                    : Icons.notifications_off,
                color: colorScheme.primary,
              ),
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Konum Paylaşımı'),
              subtitle: const Text('Üyeler konumlarını paylaşabilir'),
              value: _locationSharingEnabled,
              onChanged: (value) {
                setState(() => _locationSharingEnabled = value);
              },
              secondary: Icon(
                _locationSharingEnabled
                    ? Icons.location_on
                    : Icons.location_off,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteGroupButton(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.delete_outline, color: Colors.red, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Grubu Sil',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bu işlem geri alınamaz. Grup ve tüm verileri kalıcı olarak silinir.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showDeleteGroupDialog(context),
                icon: const Icon(Icons.delete),
                label: const Text('Grubu Sil'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteGroupDialog(BuildContext context) async {
    // BuildContext'i async gap öncesi kaydet
    if (!mounted) return;
    final bloc = context.read<GroupBloc>();
    final groupId = widget.group.id;
    final adminId = widget.group.adminId;
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            const Text('Grubu Sil'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bu grubu silmek istediğinize emin misiniz?',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '⚠️ Bu işlem geri alınamaz!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Grup kalıcı olarak silinecek\n'
                    '• Tüm üyeler gruptan çıkarılacak\n'
                    '• Grup verileri kaybolacak\n'
                    '• Güvenlik durumu geçmişi silinecek',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.red.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Grup adı: ${widget.group.name}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // BlocListener'da başarı/hata durumları dinleniyor
      // BuildContext async gap'ten önce kaydedildiği için güvenli
      bloc.add(
        DeleteGroup(
          groupId: groupId,
          adminId: adminId,
        ),
      );
    }
  }
}


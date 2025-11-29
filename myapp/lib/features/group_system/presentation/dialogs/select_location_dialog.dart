import 'package:flutter/material.dart';
import '../../../../features/multi_location/domain/entities/saved_location.dart';
import '../../../../features/multi_location/data/services/multi_location_service.dart';
import '../../../../features/multi_location/data/repositories/multi_location_repository_impl.dart';

/// Modüler konum seçim dialog'u
/// Kullanıcının kayıtlı konumlarını listeler ve birini seçtirir
class SelectLocationDialog extends StatefulWidget {
  final String? selectedLocationId;

  const SelectLocationDialog({
    super.key,
    this.selectedLocationId,
  });

  /// Dialog'u göster ve seçilen konum ID'sini döndür
  static Future<String?> show(BuildContext context, {String? selectedLocationId}) async {
    return await showDialog<String>(
      context: context,
      builder: (context) => SelectLocationDialog(selectedLocationId: selectedLocationId),
    );
  }

  @override
  State<SelectLocationDialog> createState() => _SelectLocationDialogState();
}

class _SelectLocationDialogState extends State<SelectLocationDialog> {
  late final MultiLocationService _locationService;
  List<SavedLocation> _locations = [];
  bool _isLoading = true;
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    _locationService = MultiLocationService(MultiLocationRepositoryImpl());
    _selectedLocationId = widget.selectedLocationId;
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    try {
      final locations = await _locationService.getAllLocations();
      if (mounted) {
        setState(() {
          _locations = locations;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Konumlar yüklenemedi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return AlertDialog(
      backgroundColor: colorScheme.surface,
      title: Text(
        'Konum Seç',
        style: theme.textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: colorScheme.primary,
                ),
              )
            : _locations.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'Henüz kayıtlı konumunuz yok.\nLütfen önce konum ekleyin.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _locations.length,
                    itemBuilder: (context, index) {
                      final location = _locations[index];
                      final isSelected = _selectedLocationId == location.id;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.outline.withValues(alpha: 0.1),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _selectedLocationId = location.id;
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: isSelected
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        location.name,
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          color: isSelected
                                              ? colorScheme.onPrimaryContainer
                                              : colorScheme.onSurface,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: isSelected
                                              ? colorScheme.onPrimaryContainer.withValues(alpha: 0.7)
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        location.type.displayName,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: isSelected
                                              ? colorScheme.onPrimaryContainer.withValues(alpha: 0.7)
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'İptal',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
        FilledButton(
          onPressed: _selectedLocationId != null
              ? () => Navigator.pop(context, _selectedLocationId)
              : null,
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
          child: const Text('Tamam'),
        ),
      ],
    );
  }
}


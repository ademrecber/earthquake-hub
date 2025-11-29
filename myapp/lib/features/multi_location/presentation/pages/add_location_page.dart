import 'package:flutter/material.dart';
import '../../../../core/utils/app_localizations.dart';
import '../../domain/entities/saved_location.dart';
import '../../data/services/multi_location_service.dart';
import '../../data/repositories/multi_location_repository_impl.dart';
import '../widgets/location_form_fields.dart';
import '../widgets/coordinates_form_fields.dart';

class AddLocationPage extends StatefulWidget {
  final SavedLocation? locationToEdit;

  const AddLocationPage({
    super.key,
    this.locationToEdit,
  });

  @override
  State<AddLocationPage> createState() => _AddLocationPageState();
}

class _AddLocationPageState extends State<AddLocationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  LocationType _selectedType = LocationType.home;
  bool _isLoading = false;

  late final MultiLocationService _service;

  @override
  void initState() {
    super.initState();
    _service = MultiLocationService(MultiLocationRepositoryImpl());

    if (widget.locationToEdit != null) {
      _nameController.text = widget.locationToEdit!.name;
      _latitudeController.text = widget.locationToEdit!.latitude.toString();
      _longitudeController.text = widget.locationToEdit!.longitude.toString();
      _selectedType = widget.locationToEdit!.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.locationToEdit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? AppLocalizations.translate('edit_location', 'tr')
              : AppLocalizations.translate('add_location', 'tr'),
        ),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LocationFormFields(
              nameController: _nameController,
              selectedType: _selectedType,
              onTypeChanged: (type) => setState(() => _selectedType = type),
            ),
            const SizedBox(height: 16),
            CoordinatesFormFields(
              latitudeController: _latitudeController,
              longitudeController: _longitudeController,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveLocation,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        isEditing
                            ? AppLocalizations.translate(
                                'update_location', 'tr')
                            : AppLocalizations.translate('save_location', 'tr'),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveLocation() async {
    final name = _nameController.text.trim();
    // Form data validation

    if (!_formKey.currentState!.validate()) {
      // Form validation failed
      return;
    }

    setState(() => _isLoading = true);

    final messenger = ScaffoldMessenger.of(context);

    try {
      // Form data validated

      // Konum seçilmiş mi kontrol et
      if (_latitudeController.text.isEmpty ||
          _longitudeController.text.isEmpty) {
        throw Exception('Lütfen bir konum seçin');
      }

      final latitude = double.parse(_latitudeController.text);
      final longitude = double.parse(_longitudeController.text);

      // CRITICAL: Manuel seçim yok - dataSource otomatik belirlenir
      // Konum eklendiğinde/güncellendiğinde otomatik olarak tüm konumlara göre belirlenir

      if (widget.locationToEdit != null) {
        final updatedLocation = widget.locationToEdit!.copyWith(
          name: name,
          latitude: latitude,
          longitude: longitude,
          type: _selectedType,
        );

        await _service.updateLocation(updatedLocation);
        // Location updated successfully
      } else {
        // Adding location
        await _service.addLocation(
          name: name,
          latitude: latitude,
          longitude: longitude,
          type: _selectedType,
        );
        // Location added successfully
      }

      // Başarılı işlemden sonra geri dön
      if (mounted) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Konum başarıyla eklendi'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Konum kaydedilemedi';

        // Check for specific errors
        final errorString = e.toString();
        if (errorString.contains('Free users can only add 2 locations')) {
          errorMessage =
              'Ücretsiz kullanıcılar sadece 2 konum ekleyebilir. Sınırsız konum için Premium\'a yükseltiniz.';
        } else if (errorString.contains('Location already exists')) {
          errorMessage = 'Bu konum zaten mevcut.';
        } else if (errorString.contains('Location name cannot be empty')) {
          errorMessage = 'Konum adı boş olamaz.';
        } else if (errorString.contains('Lütfen bir konum seçin')) {
          errorMessage =
              'Lütfen haritadan bir konum seçin veya mevcut konumunuzu tespit edin.';
        } else if (errorString.contains('Invalid latitude') ||
            errorString.contains('Invalid longitude')) {
          errorMessage = 'Geçersiz konum. Lütfen tekrar seçin.';
        } else if (e is FormatException) {
          errorMessage = 'Konum formatı hatalı. Lütfen tekrar seçin.';
        }

        messenger.showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

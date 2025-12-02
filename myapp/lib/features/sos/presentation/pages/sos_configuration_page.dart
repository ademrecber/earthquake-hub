import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../auth/data/services/platform_auth_service.dart';

class SosConfigurationPage extends StatefulWidget {
  const SosConfigurationPage({super.key});

  @override
  State<SosConfigurationPage> createState() => _SosConfigurationPageState();
}

class _SosConfigurationPageState extends State<SosConfigurationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    String name = prefs.getString('sos_user_name') ?? '';
    String phone = prefs.getString('sos_user_phone') ?? '';
    String notes = prefs.getString('sos_user_notes') ?? '';

    // Premium ve giriş yapmış kullanıcılar için Supabase'den çek
    if (PremiumManager.instance.isPremium && PlatformAuthService.isSignedIn) {
      try {
        final userId = PlatformAuthService.userId;
        if (userId != null) {
          final response = await Supabase.instance.client
              .from('users')
              .select('sos_name, sos_phone, sos_notes')
              .eq('id', userId)
              .single();
          
          // response null olamaz çünkü single() kullandık (hata fırlatırdı)
          
          // Supabase verisi varsa yereli güncelle
          if (response['sos_name'] != null) name = response['sos_name'] as String;
          if (response['sos_phone'] != null) phone = response['sos_phone'] as String;
          if (response['sos_notes'] != null) notes = response['sos_notes'] as String;
            
            // Yerel depolamayı senkronize et
            await prefs.setString('sos_user_name', name);
            await prefs.setString('sos_user_phone', phone);
            await prefs.setString('sos_user_notes', notes);
        }
      } catch (e) {
        // Supabase hatası - sessizce yerel veriyi kullan
        // Hata: column users.sos_name does not exist
        debugPrint('Supabase load error: $e');
      }
    }

    if (mounted) {
      setState(() {
        _nameController.text = name;
        _phoneController.text = phone;
        _notesController.text = notes;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final notes = _notesController.text.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sos_user_name', name);
    await prefs.setString('sos_user_phone', phone);
    await prefs.setString('sos_user_notes', notes);

    // Premium ve giriş yapmış kullanıcılar için Supabase'e kaydet
    if (PremiumManager.instance.isPremium && PlatformAuthService.isSignedIn) {
      try {
        final userId = PlatformAuthService.userId;
        if (userId != null) {
          await Supabase.instance.client.from('users').update({
            'sos_name': name,
            'sos_phone': phone,
            'sos_notes': notes,
          }).eq('id', userId);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚠️ Buluta kaydedilemedi: $e'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Acil durum bilgileri kaydedildi'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // true: değişiklik yapıldı
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Acil Durum Bilgileri'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoCard(),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Adınız Soyadınız',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                  helperText: 'SOS mesajında görünecek isim',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Lütfen adınızı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Telefon Numaranız',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                  helperText: 'Size ulaşılması için',
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Lütfen telefon numaranızı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Acil Durum Notları / Hastalıklar',
                  prefixIcon: Icon(Icons.medical_information),
                  border: OutlineInputBorder(),
                  helperText: 'Örn: Diyabet hastasıyım, kan grubum A+',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'KAYDET',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      color: Colors.amber.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.amber.shade900),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Bu bilgiler, SOS çağrısı yaptığınızda otomatik olarak mesajınıza eklenecektir. Lütfen güncel tutun.',
                style: TextStyle(color: Colors.amber.shade900),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


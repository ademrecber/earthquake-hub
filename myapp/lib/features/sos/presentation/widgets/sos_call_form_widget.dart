import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sos_bloc.dart';
import '../bloc/sos_event.dart';
import '../bloc/sos_state.dart';
import '../../../../core/premium/premium_manager.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../services/sos_location_service.dart';

/// SOS çağrısı form widget'ı
/// CRITICAL: Konum parametreleri kaldırıldı - konum sadece izin verildiğinde alınacak
class SosCallFormWidget extends StatefulWidget {
  const SosCallFormWidget({super.key});

  @override
  State<SosCallFormWidget> createState() => _SosCallFormWidgetState();
}

class _SosCallFormWidgetState extends State<SosCallFormWidget> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isLoading = false;
  bool? _canSendSos;

  @override
  void initState() {
    super.initState();
    _checkCanSendSos();
  }

  Future<void> _checkCanSendSos() async {
    // TODO: Dependency injection ile SosService alınacak
    // Şimdilik direkt kontrol ediyoruz
    try {
      final isPremium = PremiumManager.instance.isPremium;
      if (isPremium) {
        setState(() {
          _canSendSos = true;
        });
        return;
      }

      // Free kullanıcı kontrolü
      // TODO: SharedPreferences kontrolü eklenecek
      setState(() {
        _canSendSos = true; // Şimdilik true
      });
    } catch (e) {
      setState(() {
        _canSendSos = false;
      });
    }
  }

  Future<void> _sendSosCall() async {
    if (!_formKey.currentState!.validate()) return;

    // CRITICAL: Premium kullanıcılar için giriş kontrolü
    // Free kullanıcılar için giriş zorunlu değil (anonymous ID kullanılacak)
    final isPremium = PremiumManager.instance.isPremium;
    if (isPremium && (!PlatformAuthService.isSignedIn || PlatformAuthService.userId == null)) {
      if (!mounted) return;
      final shouldLogin = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Giriş Gerekli'),
          content: const Text('Premium kullanıcılar için giriş yapmanız gerekiyor (geçmiş kaydediliyor).'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Giriş Yap'),
            ),
          ],
        ),
      );

      if (shouldLogin == true && mounted) {
        // Giriş sayfasına yönlendir
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
        
        // Giriş başarılıysa tekrar dene
        if (result == true && mounted && PlatformAuthService.isSignedIn) {
          _sendSosCall(); // Recursive call - giriş yapıldı, tekrar dene
        }
      }
      return;
    }

    // MERKEZI SERVIS: SosLocationService kullan
    try {
      final locationService = SosLocationService();
      
      // Merkezi servisten konum al
      final position = await locationService.getCurrentLocation(forceRefresh: false);
      
      if (position == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konum alınamadı. Lütfen konum iznini kontrol edin.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      if (!mounted) return;

      // İzin verildi ve konum alındı - SOS çağrısı gönder
      context.read<SosBloc>().add(
            SendSosCall(
              userName: _nameController.text.trim(),
              phone: _phoneController.text.trim(),
              message: _messageController.text.trim().isEmpty
                  ? null
                  : _messageController.text.trim(),
              latitude: position.latitude,
              longitude: position.longitude,
            ),
          );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Konum alınamadı: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return BlocListener<SosBloc, SosState>(
      listener: (context, state) {
        if (state is SosActiveCallLoaded) {
          // Premium kullanıcılar için aktif çağrı yüklendi - dialog'u kapat
          setState(() {
            _isLoading = false;
          });
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ SOS çağrınız gönderildi ve aktif'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else if (state is SosCallSent) {
          // Free kullanıcılar için sadece sent state'i
          setState(() {
            _isLoading = false;
          });
          if (mounted) {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ SOS çağrınız gönderildi'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else if (state is SosNoActiveCall) {
          // Free kullanıcılar için aktif çağrı yok (normal)
          setState(() {
            _isLoading = false;
          });
        } else if (state is SosError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
          );
          setState(() {
            _isLoading = false;
          });
        }
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // SOS İkonu - Hafif Neon Efekt
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade900,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.6),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.4),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.sos,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Başlık - Minimalist
              Text(
                'SOS Yardım Çağrısı',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              
              // Alt başlık
              Text(
                'Acil durum yardım sistemi',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Bilgilendirme Notu - Minimalist Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Önemli Bilgilendirme',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildInfoItem(
                        icon: Icons.person_outline,
                        text: 'Adınız',
                        theme: theme,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        icon: Icons.phone_outlined,
                        text: 'Telefon Numaranız',
                        theme: theme,
                      ),
                      const SizedBox(height: 12),
                      _buildInfoItem(
                        icon: Icons.location_on_outlined,
                        text: 'Canlı Konumunuz',
                        theme: theme,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: theme.colorScheme.onSurface,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Bu bilgiler 30 km yakınındaki kullanıcılarla paylaşılacaktır.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

                const SizedBox(height: 24),

              // Limit uyarısı
              if (_canSendSos == false)
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Günlük SOS hakkınızı kullandınız. Premium\'a yükseltin.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              if (_canSendSos == false) const SizedBox(height: 24),

              // İsim - Minimalist
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Adınız',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Adınızı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Telefon - Minimalist
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Telefon Numaranız',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Telefon numaranızı girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Mesaj (opsiyonel) - Minimalist
              TextFormField(
                controller: _messageController,
                decoration: InputDecoration(
                  labelText: 'Mesaj (Opsiyonel)',
                  prefixIcon: const Icon(Icons.message_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  hintText: 'Yardım talebinizi açıklayın...',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              // Gönder Butonu - Minimalist
              ElevatedButton.icon(
                onPressed: (_canSendSos == false || _isLoading)
                    ? null
                    : _sendSosCall,
                icon: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isLoading ? 'Gönderiliyor...' : 'SOS Çağrısı Gönder',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String text,
    required ThemeData theme,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Diğer kullanıcılar $text erişecek',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }
}


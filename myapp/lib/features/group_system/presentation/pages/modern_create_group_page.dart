import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/family_group.dart';
import '../bloc/group_bloc.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../../core/premium/premium_manager.dart';

/// Modern Create Group Page - Modern ve çekici grup oluşturma sayfası
/// PROJECT_PLAN.md: Premium Features - Grup Oluşturma
class ModernCreateGroupPage extends StatefulWidget {
  const ModernCreateGroupPage({super.key});

  @override
  State<ModernCreateGroupPage> createState() => _ModernCreateGroupPageState();
}

class _ModernCreateGroupPageState extends State<ModernCreateGroupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  double _minMagnitude = 4.0;
  double _maxDistanceKm = 100.0;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (!_formKey.currentState!.validate()) return;
    if (!PremiumManager.instance.isPremium) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Grup oluşturma premium özelliğidir'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Premium aktifse grup oluşturulabilir
      // Ama Firestore'a yazmak için authenticated olmak gerekiyor
      final userId = PlatformAuthService.userId;
      
      if (userId == null) {
        // Kullanıcı giriş yapmamış - Firestore'a yazmak için giriş gerekli
        if (!mounted) {
          setState(() => _isLoading = false);
          return;
        }
        
        final shouldLogin = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Giriş Gerekli'),
            content: const Text(
              'Grup oluşturmak için giriş yapmanız gerekiyor.\n\n'
              'Firestore\'a veri kaydetmek için kimlik doğrulama gereklidir.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('İptal'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Giriş Yap'),
              ),
            ],
          ),
        );
        
        if (!mounted) {
          setState(() => _isLoading = false);
          return;
        }
        
        if (shouldLogin == true) {
          // Login sayfasına yönlendir
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const LoginPage(),
            ),
          );
          
          if (!mounted) {
            setState(() => _isLoading = false);
            return;
          }
          
          // Giriş yapıldıysa tekrar dene (recursive çağrıyı önlemek için userId kontrolü yap)
          if (result == true && PlatformAuthService.userId != null) {
            // Giriş yapıldı, tekrar dene
            _createGroup();
            return; // İlk çağrıdan çık
          }
        }
        setState(() => _isLoading = false);
        return;
      }
      
      // Kullanıcı adı için basit bir varsayılan değer
      final userName = PlatformAuthService.currentUser?.displayName ?? 'Kullanıcı';

      final settings = GroupSettings(
        locationSharingEnabled: true,
        earthquakeAlertsEnabled: true,
        autoSafetyCheck: true,
        safetyCheckIntervalMinutes: 30,
        alertRadius: _maxDistanceKm,
        minMagnitude: _minMagnitude,
        maxDistanceKm: _maxDistanceKm,
      );

      context.read<GroupBloc>().add(
        CreateGroup(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          adminId: userId,
          adminName: userName,
          settings: settings,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Grup Oluştur'),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
      ),
      body: BlocListener<GroupBloc, GroupState>(
        listener: (context, state) {
          if (state is GroupSuccess) {
            Navigator.pop(context, true);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state is GroupError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue.shade400,
                        Colors.blue.shade600,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.group_add, color: Colors.white, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Aile Grubu Oluştur',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Aileniz ve arkadaşlarınızla güvenlik takibi yapın',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Group Name
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Grup Adı',
                    hintText: 'Örn: Ailem, Arkadaşlarım',
                    prefixIcon: const Icon(Icons.label),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Grup adı gerekli';
                    }
                    if (value.trim().length < 3) {
                      return 'Grup adı en az 3 karakter olmalı';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Açıklama',
                    hintText: 'Grup hakkında kısa bilgi',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Açıklama gerekli';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                
                // Settings Header
                Text(
                  'Deprem Uyarı Ayarları',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Min Magnitude
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning, color: Colors.orange.shade600),
                            const SizedBox(width: 8),
                            Text(
                              'Minimum Büyüklük',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'M${_minMagnitude.toStringAsFixed(1)}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange.shade600,
                          ),
                        ),
                        Slider(
                          value: _minMagnitude,
                          min: 3.0,
                          max: 7.0,
                          divisions: 40,
                          label: 'M${_minMagnitude.toStringAsFixed(1)}',
                          onChanged: (value) {
                            setState(() => _minMagnitude = value);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Max Distance
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on, color: Colors.blue.shade600),
                            const SizedBox(width: 8),
                            Text(
                              'Maksimum Mesafe',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${_maxDistanceKm.toStringAsFixed(0)} km',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade600,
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
                ),
                const SizedBox(height: 32),
                
                // Create Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createGroup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Grup Oluştur',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


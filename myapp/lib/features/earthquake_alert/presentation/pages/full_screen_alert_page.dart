import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/earthquake_alert.dart';
import '../../domain/enums/alert_severity.dart';
import '../controllers/full_screen_alert_controller.dart';
// import '../../../group_system/presentation/widgets/safety_status_widget.dart'; // REMOVED
import '../../../group_system/data/services/group_earthquake_notification_manager.dart';
import '../../../group_system/group_system_injection.dart';
import '../../../group_system/domain/entities/family_group.dart'; // SafetyStatus için
import '../../../group_system/domain/repositories/group_repository.dart';
import '../../../auth/data/services/platform_auth_service.dart';
import '../../../sos/sos_injection.dart'; // sosLocator için
import '../../../sos/presentation/bloc/sos_bloc.dart'; // SosBloc için
import '../../../sos/presentation/bloc/sos_event.dart'; // SendSosCall için
import '../../../sos/presentation/services/sos_location_service.dart'; // Konum için
import '../../data/services/shake_intensity_calculator.dart'; // Sarsıntı tahmini için

class FullScreenAlertPage extends StatefulWidget {
  const FullScreenAlertPage({super.key, required this.alert});

  final EarthquakeAlert alert;

  @override
  State<FullScreenAlertPage> createState() => _FullScreenAlertPageState();
}

class _FullScreenAlertPageState extends State<FullScreenAlertPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Performans için: Grup listesi cache
  List<FamilyGroup>? _cachedGroups;
  DateTime? _groupsCacheTime;
  static const _cacheExpiry = Duration(minutes: 5);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    FullScreenAlertController.instance.clearActiveAlert();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF8B0000),
                Color(0xFFD32F2F),
                Color(0xFFFF7043),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.white, size: 32),
                    const SizedBox(width: 8),
                    Text(
                      'ANLIK DEPREM UYARISI',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _buildPulseWave(),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'M${alert.earthquake.magnitude.toStringAsFixed(1)}',
                            style: theme.textTheme.displayLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 64,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            alert.earthquake.location,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            alert.distanceFromUserKm < 1
                                ? '${(alert.distanceFromUserKm * 1000).toInt()} metre uzaklıkta'
                                : '${alert.distanceFromUserKm.toStringAsFixed(1)} km uzaklıkta',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Sarsıntı tahmini mesajı
                          _buildShakeIntensityMessage(alert),
                          const SizedBox(height: 24),
                          _buildSeverityChip(alert),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              _buildActionButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Sismik dalga animasyonu (Deprem Ağı uygulamasındaki gibi)
  Widget _buildPulseWave() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Çoklu dalga efekti (3 dalga)
        return Stack(
          alignment: Alignment.center,
          children: [
            // 1. Dalga (en dış)
            _buildWaveCircle(_controller.value * 2, 0.3),
            // 2. Dalga (orta)
            _buildWaveCircle((_controller.value * 2) - 0.33, 0.5),
            // 3. Dalga (iç)
            _buildWaveCircle((_controller.value * 2) - 0.66, 0.7),
          ],
        );
      },
    );
  }

  /// Tek bir dalga çemberi
  Widget _buildWaveCircle(double progress, double baseOpacity) {
    final value = (progress % 1.0) + 1.0;
    final opacity = (baseOpacity / value).clamp(0.0, 1.0);

    return Transform.scale(
      scale: value,
      child: Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
          border: Border.all(
            color: Colors.white.withValues(alpha: opacity * 0.5),
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildShakeIntensityMessage(EarthquakeAlert alert) {
    final shakeIntensity =
        ShakeIntensityCalculator.getShakeIntensityFromAlert(alert);
    final shakeText =
        ShakeIntensityCalculator.getShakeIntensityText(shakeIntensity);

    // Mesaj rengi sarsıntı şiddetine göre
    Color messageColor;
    IconData messageIcon;
    if (shakeIntensity == ShakeIntensity.violent ||
        shakeIntensity == ShakeIntensity.severe) {
      messageColor = Colors.red.shade300;
      messageIcon = Icons.warning;
    } else if (shakeIntensity == ShakeIntensity.veryStrong ||
        shakeIntensity == ShakeIntensity.strong) {
      messageColor = Colors.orange.shade300;
      messageIcon = Icons.info;
    } else {
      messageColor = Colors.yellow.shade300;
      messageIcon = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: messageColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: messageColor.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(messageIcon, color: messageColor, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              shakeText,
              style: TextStyle(
                color: messageColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityChip(EarthquakeAlert alert) {
    final color = alert.severity.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white30, width: 2),
      ),
      child: Text(
        alert.severity.displayName.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // GÜVENDEYİM BUTONU
          ElevatedButton(
            onPressed: () async {
              // Önce bildirimi kapat (kullanıcı deneyimi için)
              if (context.mounted) {
                Navigator.of(context).pop();
                FullScreenAlertController.instance.clearActiveAlert();
              }

              // Sonra grup durumunu güncelle: GÜVENDE (arka planda)
              // Sadece grup kriterlerine uyan gruplar için
              unawaited(_updateGroupSafetyStatus(
                context,
                SafetyStatus.safe,
              ));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.check_circle, size: 32),
                SizedBox(width: 16),
                Text(
                  'GÜVENDEYİM',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // YARDIM LAZIM / SOS BUTONU
          ElevatedButton(
            onPressed: () async {
              // Önce bildirimi kapat (kullanıcı deneyimi için)
              if (context.mounted) {
                Navigator.of(context).pop();
                FullScreenAlertController.instance.clearActiveAlert();
              }

              // Sonra grup durumunu güncelle: TEHLİKEDE (arka planda)
              unawaited(_updateGroupSafetyStatus(
                context,
                SafetyStatus.needHelp,
              ));

              // Otomatik SOS başlat
              if (context.mounted) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) {
                    _triggerAutomaticSos(context);
                  }
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.sos, size: 32),
                SizedBox(width: 16),
                Text(
                  'YARDIM LAZIM (SOS)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Otomatik SOS Tetikleme - Widget açmadan direkt gönder
  Future<void> _triggerAutomaticSos(BuildContext context) async {
    try {
      // 1. Kayıtlı kullanıcı bilgilerini al
      final prefs = await SharedPreferences.getInstance();
      final userName = prefs.getString('sos_user_name') ?? '';
      final phone = prefs.getString('sos_user_phone') ?? '';

      // Bilgiler eksikse kullanıcıyı bilgilendir ve çık
      if (userName.isEmpty || phone.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ SOS göndermek için önce adınızı ve telefon numaranızı kaydetmeniz gerekiyor.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      // 2. Konum al
      final locationService = SosLocationService();
      final position =
          await locationService.getCurrentLocation(forceRefresh: true);

      if (position == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ Konum alınamadı. Lütfen konum iznini kontrol edin.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // 3. Mesaj oluştur
      final message =
          'ACİL DURUM: ${widget.alert.earthquake.magnitude}M büyüklüğünde deprem oldu! Yanımdaki deprem: ${widget.alert.nearestLocationName}';

      // 4. SosBloc'a event gönder (widget açmadan)
      final sosBloc = sosLocator<SosBloc>();
      sosBloc.add(SendSosCall(
        userName: userName,
        phone: phone,
        message: message,
        latitude: position.latitude,
        longitude: position.longitude,
      ));

      if (kDebugMode) {
        print('✅ [FullScreenAlert] Otomatik SOS gönderildi: $userName, $phone');
      }

      // 5. Kullanıcıya bilgi ver
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '🚨 SOS çağrısı gönderildi!',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ [FullScreenAlert] Otomatik SOS gönderme hatası: $e');
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❌ SOS gönderilemedi: ${e.toString()}',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Grup durumunu güncelle (tam ekran alert'ten)
  /// Retry mekanizması, offline queue desteği ve performans optimizasyonları ile
  /// CRITICAL: Sadece grup kriterlerine uyan gruplar için durum güncellenir
  Future<void> _updateGroupSafetyStatus(
    BuildContext context,
    SafetyStatus status,
  ) async {
    try {
      final userId = PlatformAuthService.userId;
      if (userId == null || userId.isEmpty) {
        if (kDebugMode) {
          print('⚠️ Kullanıcı giriş yapmamış, grup durumu güncellenemiyor');
        }
        return;
      }

      final earthquakeManager =
          groupSystemLocator<GroupEarthquakeNotificationManager>();
      final repository = groupSystemLocator<GroupRepository>();

      // Performans: Cache'den grupları al (5 dakika geçerli)
      List<FamilyGroup> groups;
      final now = DateTime.now();

      if (_cachedGroups != null &&
          _groupsCacheTime != null &&
          now.difference(_groupsCacheTime!) < _cacheExpiry) {
        groups = _cachedGroups!;
        if (kDebugMode) {
          print('📦 Grup listesi cache\'den alındı');
        }
      } else {
        // Retry mekanizması: 3 deneme
        int retryCount = 0;
        const maxRetries = 3;
        bool success = false;
        groups = [];

        while (retryCount < maxRetries && !success) {
          try {
            // Kullanıcının gruplarını al (retry ile)
            groups = await repository.getUserGroups(userId);
            // Cache'e kaydet
            _cachedGroups = groups;
            _groupsCacheTime = now;
            success = true;
          } catch (e) {
            retryCount++;
            if (kDebugMode) {
              print(
                  '⚠️ getUserGroups hatası (deneme $retryCount/$maxRetries): $e');
            }

            if (retryCount < maxRetries) {
              // Exponential backoff: 1s, 2s, 4s
              await Future.delayed(Duration(seconds: 1 << (retryCount - 1)));
            } else {
              // Son deneme başarısız - cache'den dene
              if (_cachedGroups != null) {
                groups = _cachedGroups!;
                if (kDebugMode) {
                  print('⚠️ Supabase bağlantı hatası, eski cache kullanılıyor');
                }
                success = true;
              } else {
                if (kDebugMode) {
                  print('❌ Grup listesi alınamadı ve cache yok');
                }
                return;
              }
            }
          }
        }
      }

      if (groups.isEmpty) {
        if (kDebugMode) {
          print('ℹ️ Kullanıcının aktif grubu yok');
        }
        return;
      }

      // Performans: Deprem bilgilerini önceden hesapla (her grup için tekrar hesaplamayı önle)
      final earthquakeMagnitude = widget.alert.earthquake.magnitude;
      final distanceFromUser = widget.alert.distanceFromUserKm;
      final earthquakeId = widget.alert.earthquake.id;

      // Her grup için durumu güncelle (retry ile)
      int successCount = 0;
      int failCount = 0;
      int skippedCount = 0; // Kriterlere uymayan gruplar

      // Paralel güncelleme için Future listesi
      final updateFutures = <Future<void>>[];

      for (final group in groups) {
        // Hızlı filtreleme: Aktif ve bildirim açık mı?
        if (!group.isActive || !group.settings.earthquakeAlertsEnabled) {
          skippedCount++;
          continue;
        }

        // CRITICAL: "Yardım lazım" için grup kriterlerini kontrol etme
        // Kriterler ister uysun ister uymasın, durum kırmızı olmalı
        if (status == SafetyStatus.needHelp) {
          // Tüm gruplara bildir (kriterler önemli değil)
          updateFutures.add(_updateSingleGroupStatus(
            earthquakeManager: earthquakeManager,
            group: group,
            userId: userId,
            earthquakeId: earthquakeId,
            status: status,
            maxRetries: 3,
          ).then((success) {
            if (success) {
              successCount++;
            } else {
              failCount++;
            }
          }));
        } else if (status == SafetyStatus.safe) {
          // "Güvendeyim" için grup kriterlerine göre kontrol
          final meetsGroupCriteria =
              earthquakeMagnitude >= group.settings.minMagnitude &&
                  distanceFromUser <= group.settings.maxDistanceKm;

          if (!meetsGroupCriteria) {
            skippedCount++;
            if (kDebugMode) {
              print(
                  '⏭️ Grup kriterlerine uymuyor, atlanıyor: ${group.name} (mag: $earthquakeMagnitude >= ${group.settings.minMagnitude}, dist: $distanceFromUser <= ${group.settings.maxDistanceKm})');
            }
            continue;
          }

          // Paralel güncelleme için Future ekle
          updateFutures.add(_updateSingleGroupStatus(
            earthquakeManager: earthquakeManager,
            group: group,
            userId: userId,
            earthquakeId: earthquakeId,
            status: status,
            maxRetries: 3,
          ).then((success) {
            if (success) {
              successCount++;
            } else {
              failCount++;
            }
          }));
        }
      }

      // Tüm güncellemeleri paralel olarak bekle
      await Future.wait(updateFutures);

      if (kDebugMode) {
        print(
            '✅ Grup durumu güncellendi: $status (Başarılı: $successCount, Başarısız: $failCount, Atlanan: $skippedCount)');
      }

      // Kullanıcıya bilgi ver (sadece başarılı veya başarısız varsa)
      if (context.mounted && (successCount > 0 || failCount > 0)) {
        if (failCount > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '⚠️ Bazı gruplara durumunuz iletilemedi ($failCount grup). İnternet bağlantınızı kontrol edin.',
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
            ),
          );
        } else if (successCount > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ Durumunuz $successCount gruba iletildi',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else if (skippedCount > 0 && successCount == 0) {
        // Hiçbir grup kriterlere uymuyorsa sessizce geç (kullanıcıya bilgi verme)
        if (kDebugMode) {
          print('ℹ️ Hiçbir grup kriterlere uymadı, durum güncellenmedi');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Grup durumu güncelleme genel hatası: $e');
      }
      // Hata durumunda sessizce geç (kullanıcı deneyimini bozmamak için)
    }
  }

  /// Tek bir grup için durum güncelleme (retry ile)
  Future<bool> _updateSingleGroupStatus({
    required GroupEarthquakeNotificationManager earthquakeManager,
    required FamilyGroup group,
    required String userId,
    required String earthquakeId,
    required SafetyStatus status,
    required int maxRetries,
  }) async {
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        await earthquakeManager.updateMemberStatus(
          groupId: group.id,
          memberId: userId,
          earthquakeId: earthquakeId,
          status: status,
        );
        return true;
      } catch (e) {
        retryCount++;
        if (kDebugMode) {
          print(
              '⚠️ Grup durumu güncelleme hatası (deneme $retryCount/$maxRetries): ${group.name} - $e');
        }

        if (retryCount < maxRetries) {
          await Future.delayed(Duration(seconds: 1 << (retryCount - 1)));
        } else {
          if (kDebugMode) {
            print('❌ Grup durumu güncellenemedi: ${group.name}');
          }
          return false;
        }
      }
    }
    return false;
  }
}

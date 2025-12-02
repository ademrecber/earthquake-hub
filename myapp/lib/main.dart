import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/services/service_locator.dart';
import 'core/constants/app_constants.dart';
import 'core/premium/platform_billing_service.dart';
import 'shared/theme/app_theme.dart';
import 'features/earthquake/presentation/pages/earthquake_home_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/settings/settings_injection.dart';
import 'features/settings/presentation/bloc/settings_bloc.dart';
import 'features/earthquake_alert/data/services/app_lifecycle_monitor.dart';
import 'features/earthquake_alert/data/services/background_alert_service.dart';
import 'features/earthquake_alert/data/services/aws_socket_service.dart';
// DISABLED: FirestoreHistorySyncService - Supabase'e geçiş yaptık
// import 'features/earthquake_alert/data/services/firestore_history_sync_service.dart';
import 'features/firebase_realtime/data/services/firebase_fcm_service.dart';
import 'features/firebase_realtime/data/services/enhanced_background_service.dart';
import 'features/earthquake_alert/presentation/controllers/full_screen_alert_controller.dart';
import 'features/notifications/core/notification_engine.dart';
import 'core/premium/premium_manager.dart';
import 'core/premium/premium_feature_service.dart';
import 'core/services/supabase_service.dart';
import 'core/config/supabase_config.dart';
import 'generated_plugin_registrant.dart';

import 'dart:async';
import 'core/navigation/navigator_key.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = rootNavigatorKey;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FullScreenAlertController.instance.attachNavigatorKey(_rootNavigatorKey);

  // GÜVENLİK: .env dosyasını yükle (API key'ler için)
  try {
    await dotenv.load(fileName: '.env');
    if (kDebugMode) {
      print('✅ .env file loaded');
    }
  } catch (e) {
    if (kDebugMode) {
      print('⚠️ .env file not found: $e');
      print(
          '💡 .env.example dosyasını .env olarak kopyalayın ve değerleri girin');
    }
    // .env yüklenemedi - devam et (placeholder değerler kullanılacak)
  }

  // CRITICAL: Firebase'i await et (sadece FCM için - bildirim göndermek için)
  // Supabase geçişi: Firebase sadece FCM için kullanılıyor, veritabanı Supabase
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    // Firebase initialization failed - continue anyway
  }

  // SUPABASE: Firebase yerine Supabase kullanıyoruz (maliyet azaltma)
  try {
    if (SupabaseConfig.isConfigured) {
      await SupabaseService.instance.initialize(
        supabaseUrl: SupabaseConfig.supabaseUrl,
        supabaseAnonKey: SupabaseConfig.supabaseAnonKey,
      );
      if (kDebugMode) {
        print('✅ Supabase initialized');
      }
    } else {
      if (kDebugMode) {
        print('⚠️ Supabase not configured - check .env file');
      }
    }
  } catch (e) {
    if (kDebugMode) {
      print('⚠️ Supabase initialization failed: $e');
      print(
          '💡 .env dosyasını kontrol edin: SUPABASE_URL ve SUPABASE_ANON_KEY');
    }
    // Supabase initialization failed - continue anyway (fallback to Firebase)
  }

  // CRITICAL: Service Locator'ı await et (SettingsBloc için gerekli)
  // Bu olmadan uygulama açılmaz
  try {
    await setupServiceLocator();

    // KRİTİK: Tüm kritik servislerin yüklendiğini doğrula
    validateCriticalServices();

    if (kDebugMode) {
      print('✅ Main: All critical services validated successfully');
    }
  } catch (e, stackTrace) {
    // Service locator setup failed - app won't work properly
    if (kDebugMode) {
      print('❌ CRITICAL ERROR: Service Locator setup failed: $e');
      print('Stack trace: $stackTrace');
    }
    // Hata durumunda uygulama başlatılmamalı
    // Ancak production'da kullanıcıya hata ekranı gösterilebilir
    rethrow;
  }

  // TURBO MODE: AWS Socket.IO bağlantısını başlat (UI'dan önce!)
  // 0-0.5 saniye hedefi: Direkt AWS sunucuya bağlan (18.192.122.3)
  // NOT: UI'ın açılmasını beklememek için async başlatıyoruz (await kaldırdık)
  try {
    if (kDebugMode) {
      print('🚀 [Main] AWS Socket.IO bağlantısı başlatılıyor...');
      print('🌐 [Main] Sunucu: http://18.192.122.3:3000');
    }
    AwsSocketService().start(); // Await KALDIRILDI - Paralel başlat
    if (kDebugMode) {
      print('✅ [Main] AWS Socket.IO bağlantısı tetiklendi!');
    }
  } catch (e) {
    if (kDebugMode) {
      print('⚠️ [Main] AWS Socket.IO bağlantı hatası: $e');
    }
    // Hata durumunda devam et (fallback mekanizmaları var)
  }

  // CRITICAL: UI'ı göster
  runApp(const EarthquakeHubApp());

  // Tüm ağır işlemleri background'da paralel olarak başlat
  // Bu sayede UI hemen gösterilir ve frame skip'ler önlenir
  _initializeBackgroundServices();
}

/// Background servisleri paralel olarak başlat
/// Main thread'i bloklamaz, UI hemen gösterilir
/// NOT: Service Locator artık main() içinde await ediliyor
Future<void> _initializeBackgroundServices() async {
  // İlk batch: Temel servisler (paralel)
  await Future.wait([
    _initHive(),
    // _initServiceLocator() artık main() içinde await ediliyor
  ], eagerError: false);

  // İkinci batch: Platform servisleri (paralel)
  await Future.wait([
    _initBilling(),
    _initFCM(),
    _initNotificationEngine(), // KRİTİK: Merkezi bildirim sistemi
  ], eagerError: false);

  // Üçüncü batch: Premium ve sync servisleri
  scheduleMicrotask(() async {
    try {
      // Initialize Premium Manager and load status
      await PremiumManager.instance.loadPremiumStatus();
    } catch (e) {
      // Premium manager initialization failed - continue anyway
    }

    try {
      // Initialize Premium Feature Service (merkezi premium özellik yönetimi)
      await PremiumFeatureService.instance.initialize();
    } catch (e) {
      // Premium feature service initialization failed - continue anyway
    }

    // DISABLED: Firestore history sync - Supabase'e geçiş yaptık, Firestore maliyet oluşturuyor
    // try {
    //   await FirestoreHistorySyncService.instance.syncLatest();
    // } catch (e) {
    //   if (kDebugMode) {
    //     print('FirestoreHistorySyncService sync failed: $e');
    //   }
    // }

    // DEPREM UYARI SİSTEMİ - ERKEN UYARI SİSTEMİ:
    // 1. BİRİNCİL: Firebase FCM (10-15 saniye) - Sunucu tarafı push notification
    // 2. FALLBACK: BackgroundAlertService (30-60 saniye) - Firebase çalışmazsa devreye girer
    // 3. BACKGROUND: EnhancedBackgroundService - AWS Socket.IO background/terminated için
    // NOT: FirestoreRealtimeListener kaldırıldı - Firestore'a yazmıyoruz, direkt FCM gönderiyoruz

    try {
      // Initialize BackgroundAlertService (fallback sistem)
      await BackgroundAlertService.instance.initialize();
      // Akıllı fallback: Firebase sağlıklı değilse otomatik aktif olur
      await BackgroundAlertService.instance.startMonitoring();
    } catch (e) {
      // Background alert service initialization failed - continue anyway
    }

    // CRITICAL FIX: EnhancedBackgroundService'i başlat - AWS Socket.IO background/terminated için
    try {
      final enhancedService = EnhancedBackgroundService();
      await enhancedService.initialize();
      await enhancedService.startService(); // Background service'i başlat
      if (kDebugMode) {
        print('✅ EnhancedBackgroundService started - AWS Socket.IO background support enabled');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ EnhancedBackgroundService initialization failed: $e');
      }
      // EnhancedBackgroundService initialization failed - continue anyway
    }

    // NOT: AlertSubscriptionSyncService sync FirebaseFCMService._sendTokenToServer() içinde
    // zaten çağrılıyor, duplicate sync'e gerek yok
  });
}

/// Hive initialization (background)
Future<void> _initHive() async {
  try {
    await Hive.initFlutter();
  } catch (e) {
    // Hive initialization failed - continue anyway
  }
}

/// Platform Billing initialization (background)
Future<void> _initBilling() async {
  try {
    await PlatformBillingService.instance.initialize();
  } catch (e) {
    // Platform Billing initialization failed - continue anyway
  }
}

/// Firebase FCM initialization (background)
/// NOT: NotificationEngine zaten FirebaseFCMService._setupMessageHandlers() içinde initialize ediliyor
/// Ama merkezi olması için burada da initialize ediyoruz (duplicate kontrolü var)
Future<void> _initFCM() async {
  try {
    await FirebaseFCMService.instance.initialize();
  } catch (e) {
    // Firebase FCM initialization failed - continue anyway
  }
}

/// NotificationEngine initialization (background)
/// KRİTİK: Merkezi bildirim sistemi - tüm modüller bu sistemi kullanır
/// NOT: FirebaseFCMService._setupMessageHandlers() içinde de initialize ediliyor
/// Ama merkezi olması için burada da initialize ediyoruz (duplicate kontrolü var)
Future<void> _initNotificationEngine() async {
  try {
    // NotificationEngine zaten FirebaseFCMService içinde initialize ediliyor
    // Ama merkezi olması için burada da initialize ediyoruz
    await NotificationEngine.instance.initialize();
    if (kDebugMode) {
      print('✅ NotificationEngine initialized (central)');
    }
  } catch (e) {
    if (kDebugMode) {
      print('❌ NotificationEngine initialization failed: $e');
    }
    // NotificationEngine initialization failed - continue anyway
  }
}

/// Background message handler for FCM
/// CRITICAL: Bu handler ayrı bir isolate'de çalışır, bu yüzden Firebase.initializeApp() gerekli
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    // Background isolate için gerekli initialization
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    // Background isolate'de Firebase zaten initialize edilmiş olabilir
    // Ama yine de kontrol edip initialize edelim (güvenli)
    try {
      await Firebase.initializeApp();
    } catch (e) {
      // Firebase zaten initialize edilmiş olabilir, devam et
      if (kDebugMode) {
        print('⚠️ Background: Firebase already initialized or failed: $e');
      }
    }

    await NotificationEngine.instance.handleBackgroundMessage(message);
  } catch (e) {
    // Background message handler failed - ignore
    if (kDebugMode) {
      print('❌ Background message handler error: $e');
    }
  }
}

class EarthquakeHubApp extends StatefulWidget {
  const EarthquakeHubApp({super.key});

  @override
  State<EarthquakeHubApp> createState() => _EarthquakeHubAppState();
}

class _EarthquakeHubAppState extends State<EarthquakeHubApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Firebase FCM zaten tüm durumlarda çalışıyor (foreground + background)
    // Ekstra polling yapmaya gerek yok - Firebase push notification'ları dinliyoruz
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    AppLifecycleMonitor.instance.handleLifecycleChange(state);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => settingsLocator<SettingsBloc>()..add(LoadSettings()),
      child: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          ThemeMode themeMode = ThemeMode.system;

          if (state is SettingsLoaded) {
            switch (state.settings.theme) {
              case 'light':
                themeMode = ThemeMode.light;
                break;
              case 'dark':
                themeMode = ThemeMode.dark;
                break;
              case 'system':
              default:
                themeMode = ThemeMode.system;
                break;
            }
          }

          return MaterialApp(
            title: AppConstants.appName,
            navigatorKey: _rootNavigatorKey,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: const EarthquakeHomePage(),
            routes: {
              '/home': (context) => const EarthquakeHomePage(),
              '/login': (context) => const LoginPage(),
            },
            debugShowCheckedModeBanner: false,
            builder: (context, child) {
              // Ensure child exists before wrapping
              if (child == null) return const SizedBox.shrink();

              // Siyah-sarı şeritli overflow uyarılarını kaldır
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.0)),
                child: child,
              );
            },
          );
        },
      ),
    );
  }
}

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../models/earthquake_model.dart';
import '../../../../core/utils/country_timezone_service.dart';

abstract class EarthquakeRemoteDataSource {
  Future<List<EarthquakeModel>> getEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
    List<String>? networks,
  });
}

class EarthquakeRemoteDataSourceImpl implements EarthquakeRemoteDataSource {
  final Dio dio;

  static const String afadV2Api =
      'https://deprem.afad.gov.tr/apiv2/event/filter';
  static const String afadJsonApi =
      'https://deprem.afad.gov.tr/eventList?format=json';
  static const String kandilliUrl =
      'http://www.koeri.boun.edu.tr/api/1/last/30';
  static const String usgsApiUrl =
      'https://earthquake.usgs.gov/fdsnws/event/1/query';
  static const String emscApiUrl =
      'https://www.seismicportal.eu/fdsnws/event/1/query';

  EarthquakeRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<EarthquakeModel>> getEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
    List<String>? networks,
  }) async {
    if (kDebugMode) {
      debugPrint(
          '🌍 [EarthquakeDataSource] getEarthquakes çağrıldı: country=$country, networks=$networks, minMag=$minMagnitude, limit=$limit');
    }

    final List<EarthquakeModel> earthquakes = <EarthquakeModel>[];

    // Ülke kodunu API formatına çevir
    final apiCountry = _convertCountryCode(country);

    if (kDebugMode) {
      debugPrint('🌍 [EarthquakeDataSource] apiCountry: $apiCountry');
    }

    // Kullanıcının seçtiği magnitude değerini koru
    double? adjustedMagnitude = minMagnitude;

    // Network filtresi kontrol et
    // Varsayılan: EMSC (Türkiye için daha hızlı ve güncel)
    final useEmsc = networks == null || networks.contains('EMSC');
    final useAfad = networks == null || networks.contains('AFAD');
    final useUsgs = networks == null || networks.contains('USGS');

    if (kDebugMode) {
      debugPrint(
          '🌍 [EarthquakeDataSource] useEmsc=$useEmsc, useAfad=$useAfad, useUsgs=$useUsgs');
    }

    // Ülkeye göre veri kaynağı seç
    if (apiCountry == null) {
      // Global seçeneği - USGS veya EMSC kullan
      if (useEmsc) {
        try {
          final emscEarthquakes = await _getEmscEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
            country: null, // Tüm dünya
          );
          earthquakes.addAll(emscEarthquakes);
        } catch (e) {
          // EMSC Global API hatası
        }
      }
      if (useUsgs && earthquakes.isEmpty) {
        try {
          final usgsEarthquakes = await _getUsgsEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
            country: null, // Tüm dünya
          );
          earthquakes.addAll(usgsEarthquakes);
        } catch (e) {
          // USGS Global API hatası
        }
      }
    } else if (apiCountry == 'turkey') {
      // Türkiye için EMSC (öncelikli - daha hızlı ve güncel)
      if (useEmsc) {
        try {
          if (kDebugMode) {
            debugPrint(
                '🌍 [EarthquakeDataSource] Türkiye için EMSC çağrılıyor...');
          }

          final emscEarthquakes = await _getEmscEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
            country: apiCountry,
          );

          if (kDebugMode) {
            debugPrint(
                '✅ [EarthquakeDataSource] EMSC\'den ${emscEarthquakes.length} deprem geldi');
          }

          earthquakes.addAll(emscEarthquakes);
        } catch (e) {
          if (kDebugMode) {
            debugPrint('❌ [EarthquakeDataSource] EMSC API hatası: $e');
          }
          // EMSC API hatası
        }
      }

      // Türkiye için AFAD (fallback)
      if (useAfad && earthquakes.length < 10) {
        try {
          final afadEarthquakes = await _getAfadEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
          );
          earthquakes.addAll(afadEarthquakes);
        } catch (e) {
          // AFAD API hatası
        }
      }

      // USGS Türkiye bölgesi (fallback)
      if (useUsgs && earthquakes.length < 10) {
        try {
          final usgsEarthquakes = await _getUsgsEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
            country: apiCountry,
          );
          earthquakes.addAll(usgsEarthquakes);
        } catch (e) {
          // USGS Turkey API hatası
        }
      }
    } else if (useEmsc) {
      // Diğer ülkeler için EMSC (öncelikli)
      try {
        final emscEarthquakes = await _getEmscEarthquakes(
          minMagnitude: adjustedMagnitude,
          limit: limit,
          country: apiCountry,
        );
        earthquakes.addAll(emscEarthquakes);
      } catch (e) {
        // EMSC API hatası
      }
    } else if (useUsgs) {
      // Diğer ülkeler veya tüm dünya (sadece USGS seçiliyse)
      try {
        final usgsEarthquakes = await _getUsgsEarthquakes(
          minMagnitude: adjustedMagnitude,
          limit: limit,
          country: apiCountry,
        );
        earthquakes.addAll(usgsEarthquakes);
      } catch (e) {
        // USGS Global API hatası
      }
    } else {
      // USGS atlandı
    }

    // Tarihe göre sırala
    earthquakes.sort((a, b) => b.dateTime.compareTo(a.dateTime));

    final result = earthquakes.take(limit ?? 50).toList();

    if (kDebugMode) {
      debugPrint(
          '✅ [EarthquakeDataSource] Toplam ${result.length} deprem döndürülüyor');
    }

    return result;
  }

  // AFAD v2 API - Canlı veri (30sn polling için)
  Future<List<EarthquakeModel>> fetchAfadV2Realtime({
    double? minMagnitude,
    int limit = 50,
    Duration? timeRange, // Özelleştirilebilir zaman aralığı
  }) async {
    final now = DateTime.now();
    // Liste sayfası için 7 gün, background monitoring için 6 saat
    final start = now.subtract(timeRange ?? const Duration(hours: 6));

    final uri = Uri.parse(afadV2Api).replace(queryParameters: {
      'start': start.toIso8601String().substring(0, 19),
      'end': now.toIso8601String().substring(0, 19),
      'format': 'json',
      'limit': limit.toString(),
      'orderby': 'timedesc', // En yeni önce
      if (minMagnitude != null) 'minmag': minMagnitude.toString(),
      'minlat': '36', 'maxlat': '42', // Türkiye sınırları
      'minlon': '26', 'maxlon': '45',
    });

    try {
      final response = await http.get(uri, headers: {
        'Accept': 'application/json',
        'User-Agent': 'Flutter/DepremApp v1.0',
      });

      // AFAD v2 API çağrısı

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final earthquakes = data
            .map<EarthquakeModel>((json) => EarthquakeModel.fromAfadJson(json))
            .where((eq) => eq.magnitude > 0)
            .toList();

        // AFAD v2 deprem verisi yüklendi
        return earthquakes;
      }
      return [];
    } catch (e) {
      // AFAD v2 hatası
      return [];
    }
  }

  Future<List<EarthquakeModel>> _getAfadEarthquakes({
    double? minMagnitude,
    int? limit,
  }) async {
    // Önce son 12 saatlik veriyi çek (en güncel depremler)
    final recentData = await fetchAfadV2Realtime(
      minMagnitude: minMagnitude,
      limit: limit ?? 50,
      timeRange: const Duration(hours: 12),
    );

    // Eğer yeterli veri varsa doğrudan döndür
    if (recentData.length >= 10) {
      return recentData;
    }

    // Yetmezse - listeyi doldurmak için 7 günlük geniş veri çek
    final extendedData = await fetchAfadV2Realtime(
      minMagnitude: minMagnitude,
      limit: limit ?? 50,
      timeRange: const Duration(days: 7),
    );

    // İki listeyi birleştir ve tekrarlayanları temizle
    final mergedMap = <String, EarthquakeModel>{};
    for (final eq in [...recentData, ...extendedData]) {
      mergedMap[eq.id] = eq;
    }

    final mergedList = mergedMap.values.toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    if (mergedList.isNotEmpty) {
      return mergedList.take(limit ?? 50).toList();
    }

    // Fallback: Eski API'ler
    try {
      final endpoints = [afadJsonApi, kandilliUrl];

      for (final endpoint in endpoints) {
        try {
          final response = await dio.get(endpoint,
              options: Options(
                sendTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
                headers: {'User-Agent': 'EarthquakeHub/1.0'},
              ));

          if (response.statusCode == 200 && response.data != null) {
            List<dynamic> data = response.data is List
                ? response.data
                : (response.data as Map)['result'] ?? [];

            return data
                .map((json) => EarthquakeModel.fromAfadJson(json))
                .where((eq) => eq.magnitude > 0)
                .toList();
          }
        } catch (e) {
          continue;
        }
      }
      return [];
    } catch (e) {
      // AFAD Fallback hatası
      return [];
    }
  }

  /// EMSC API - Avrupa ve çevresi için (Türkiye dahil)
  /// MODÜLER: Her ülkenin yerel saatine göre tarih formatı
  Future<List<EarthquakeModel>> _getEmscEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint(
            '🌍 [EMSC] API çağrılıyor: country=$country, minMag=$minMagnitude, limit=$limit');
      }

      // Ülke kodunu normalize et (turkey -> tr, vb.)
      String? normalizedCountry = country?.toLowerCase();
      if (normalizedCountry == 'turkey') normalizedCountry = 'tr';

      // Türkiye için 2 saat, Global için 12 saat - daha güncel veri
      final hours = normalizedCountry == 'tr' ? 2 : 12;

      // EMSC API her ülkenin YEREL SAATİNE göre çalışır
      // Örnek: Türkiye için UTC+3, yani 20:20 Türkiye saati = 17:20 UTC
      // EMSC API'ye 20:20 (Türkiye saati) göndermeliyiz, UTC değil!

      // Şu anki UTC zamanı al
      final nowUtc =
          DateTime.now().toUtc().subtract(const Duration(minutes: 1));
      final startTimeUtc = nowUtc.subtract(Duration(hours: hours));

      // Ülkenin yerel saatine göre formatla (EMSC API için)
      final nowStr =
          CountryTimezoneService.formatEmscDate(nowUtc, normalizedCountry);
      final startStr = CountryTimezoneService.formatEmscDate(
          startTimeUtc, normalizedCountry);

      if (kDebugMode) {
        final offset = CountryTimezoneService.getUtcOffset(normalizedCountry);
        debugPrint(
            '🕐 [EMSC] Timezone: ${normalizedCountry ?? "Global"} (UTC${offset >= 0 ? "+" : ""}$offset)');
        debugPrint('🕐 [EMSC] UTC: $nowUtc → Yerel: $nowStr');
        debugPrint('🕐 [EMSC] Start UTC: $startTimeUtc → Yerel: $startStr');
      }

      // EMSC API validasyonu: starttime endtime'dan önce olmalı
      if (startTimeUtc.isAfter(nowUtc)) {
        if (kDebugMode) {
          debugPrint('⚠️ [EMSC] Start time is after end time, adjusting...');
        }
        // Geçersiz tarih aralığı - son 12 saatlik veri çek
        final adjustedStart = nowUtc.subtract(const Duration(hours: 12));
        final adjustedStartStr = CountryTimezoneService.formatEmscDate(
            adjustedStart, normalizedCountry);
        final queryParams = {
          'format': 'geojson',
          'starttime': adjustedStartStr,
          'endtime': nowStr,
          if (minMagnitude != null && minMagnitude >= 2.0)
            'minmagnitude': minMagnitude.toStringAsFixed(1),
          'limit': (limit ?? 50).toString(),
        };

        if (kDebugMode) {
          debugPrint('📡 [EMSC] API URL: $emscApiUrl');
          debugPrint('📡 [EMSC] Query params (adjusted): $queryParams');
        }

        final response = await dio.get(
          emscApiUrl,
          queryParameters: queryParams,
          options: Options(
            validateStatus: (status) =>
                status! < 500, // 400-499 hatalarını handle et
          ),
        );

        if (response.statusCode == 200 && response.data != null) {
          final features = response.data['features'] ?? [];
          final earthquakes = features
              .map<EarthquakeModel>(
                  (json) => EarthquakeModel.fromEmscJson(json))
              .where((eq) => eq.magnitude > 0)
              .toList();
          return earthquakes;
        }

        if (kDebugMode) {
          debugPrint('⚠️ [EMSC] API returned status ${response.statusCode}');
          if (response.statusCode == 400) {
            debugPrint(
                '⚠️ [EMSC] Bad request - API might be temporarily unavailable');
          }
        }
        return [];
      }

      final queryParams = {
        'format': 'geojson',
        'starttime': startStr,
        'endtime': nowStr,
        if (minMagnitude != null && minMagnitude >= 2.0)
          'minmagnitude':
              minMagnitude.toStringAsFixed(1), // "2.0" string olarak gönder
        'limit': (limit ?? 50).toString(),
      };

      // GLOBAL SORGU: Ülke bazlı koordinat sınırları kaldırıldı
      // Tüm dünyadan deprem verisi çekiliyor

      if (kDebugMode) {
        debugPrint('📡 [EMSC] API URL: $emscApiUrl');
        debugPrint('📡 [EMSC] Query params: $queryParams');
      }

      final response = await dio.get(
        emscApiUrl,
        queryParameters: queryParams,
        options: Options(
          validateStatus: (status) =>
              status! < 500, // 400-499 hatalarını handle et
        ),
      );

      if (kDebugMode) {
        debugPrint('📡 [EMSC] API yanıtı: status=${response.statusCode}');
      }

      if (response.statusCode == 200 && response.data != null) {
        final features = response.data['features'] ?? [];

        if (kDebugMode) {
          debugPrint('✅ [EMSC] ${features.length} deprem bulundu');
        }

        final earthquakes = features
            .map<EarthquakeModel>((json) => EarthquakeModel.fromEmscJson(json))
            .where((eq) => eq.magnitude > 0)
            .toList();

        if (kDebugMode) {
          debugPrint(
              '✅ [EMSC] ${earthquakes.length} deprem parse edildi (magnitude > 0)');
        }

        return earthquakes;
      }

      if (kDebugMode) {
        debugPrint(
            '⚠️ [EMSC] Beklenmeyen yanıt: status=${response.statusCode}');
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('❌ [EMSC] API hatası: $e');
        // 400 Bad Request hatası genellikle geçici bir API sorunu veya parametre hatası
        if (e.toString().contains('400') ||
            e.toString().contains('bad response')) {
          debugPrint(
              '⚠️ [EMSC] 400 Bad Request - API parametreleri geçersiz olabilir veya API geçici olarak kullanılamıyor');
        }
      }
      // Hata durumunda boş liste döndür (fallback mekanizması çalışacak)
      return [];
    }
  }

  Future<List<EarthquakeModel>> _getUsgsEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
  }) async {
    try {
      // Türkiye için 2 saat, Global için 12 saat - daha güncel veri
      final hours = country == 'turkey' ? 2 : 12;

      final queryParams = {
        'format': 'geojson',
        'starttime':
            DateTime.now().subtract(Duration(hours: hours)).toIso8601String(),
        'endtime': DateTime.now().toIso8601String(),
        if (minMagnitude != null && minMagnitude >= 2.5)
          'minmagnitude': minMagnitude,
        'limit': limit ?? 50,
        'orderby': 'time',
      };

      // GLOBAL SORGU: Ülke bazlı koordinat sınırları kaldırıldı
      // Tüm dünyadan deprem verisi çekiliyor

      final response = await dio.get(usgsApiUrl, queryParameters: queryParams);

      if (response.statusCode == 200 && response.data != null) {
        final features = response.data['features'] ?? [];
        return features
            .map<EarthquakeModel>((json) => EarthquakeModel.fromUsgsJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  String? _convertCountryCode(String? countryCode) {
    switch (countryCode) {
      case 'GLOBAL':
        return null; // Global için sınır yok
      case 'TR':
        return 'turkey';
      case 'US':
        return 'usa';
      case 'JP':
        return 'japan';
      case 'IT':
        return 'italy';
      case 'GR':
        return 'greece';
      case 'CL':
        return 'chile';
      case 'ID':
        return 'indonesia';
      case 'MX':
        return 'mexico';
      case 'PH':
        return 'philippines';
      case 'NZ':
        return 'newzealand';
      case 'IR':
        return 'iran';
      case 'CN':
        return 'china';
      case 'IN':
        return 'india';
      case 'AF':
        return 'afghanistan';
      case 'PE':
        return 'peru';
      case 'EC':
        return 'ecuador';
      case 'GT':
        return 'guatemala';
      default:
        return countryCode;
    }
  }

  // KALDIRILDI: Global sorgu yapılıyor, ülke bazlı koordinat sınırları gereksiz
  // Tüm dünyadan deprem verisi çekiliyor
}

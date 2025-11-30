import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../models/earthquake_model.dart';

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

  static const String afadV2Api = 'https://deprem.afad.gov.tr/apiv2/event/filter';
  static const String afadJsonApi = 'https://deprem.afad.gov.tr/eventList?format=json';
  static const String kandilliUrl = 'http://www.koeri.boun.edu.tr/api/1/last/30';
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
      debugPrint('🌍 [EarthquakeDataSource] getEarthquakes çağrıldı: country=$country, networks=$networks, minMag=$minMagnitude, limit=$limit');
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
      debugPrint('🌍 [EarthquakeDataSource] useEmsc=$useEmsc, useAfad=$useAfad, useUsgs=$useUsgs');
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
            debugPrint('🌍 [EarthquakeDataSource] Türkiye için EMSC çağrılıyor...');
          }
          
          final emscEarthquakes = await _getEmscEarthquakes(
            minMagnitude: adjustedMagnitude,
            limit: limit,
            country: apiCountry,
          );
          
          if (kDebugMode) {
            debugPrint('✅ [EarthquakeDataSource] EMSC\'den ${emscEarthquakes.length} deprem geldi');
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
      debugPrint('✅ [EarthquakeDataSource] Toplam ${result.length} deprem döndürülüyor');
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
          final response = await dio.get(endpoint, options: Options(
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
  Future<List<EarthquakeModel>> _getEmscEarthquakes({
    double? minMagnitude,
    int? limit,
    String? country,
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('🌍 [EMSC] API çağrılıyor: country=$country, minMag=$minMagnitude, limit=$limit');
      }
      
      // Türkiye için 2 saat, Global için 12 saat - daha güncel veri
      final hours = country == 'turkey' ? 2 : 12;

      // EMSC FDSN API query parameters
      // Note: EMSC API doesn't support 'orderby' parameter - results are sorted by time by default
      final now = DateTime.now().toUtc();
      final startTime = now.subtract(Duration(hours: hours));
      
      final queryParams = {
        'format': 'geojson',
        'starttime': startTime.toIso8601String(),
        'endtime': now.toIso8601String(),
        if (minMagnitude != null && minMagnitude >= 2.0)
          'minmagnitude': minMagnitude.toString(),
        'limit': (limit ?? 50).toString(),
      };

      // Ülkeye göre koordinat sınırları ekle
      _addCountryBounds(queryParams, country);

      if (kDebugMode) {
        debugPrint('📡 [EMSC] API URL: $emscApiUrl');
        debugPrint('📡 [EMSC] Query params: $queryParams');
      }

      final response = await dio.get(emscApiUrl, queryParameters: queryParams);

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
          debugPrint('✅ [EMSC] ${earthquakes.length} deprem parse edildi (magnitude > 0)');
        }
        
        return earthquakes;
      }
      
      if (kDebugMode) {
        debugPrint('⚠️ [EMSC] Beklenmeyen yanıt: status=${response.statusCode}');
      }
      
      return [];
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('❌ [EMSC] API hatası: $e');
        debugPrint('📚 Stack trace: $stackTrace');
      }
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

      // Ülkeye göre koordinat sınırları ekle
      _addCountryBounds(queryParams, country);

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

  void _addCountryBounds(Map<String, dynamic> queryParams, String? country) {
    if (country == null) {
      // Global için koordinat sınırı yok, tüm dünya
      return;
    }

    switch (country) {
      case 'turkey':
        queryParams['minlatitude'] = 35.0;
        queryParams['maxlatitude'] = 43.0;
        queryParams['minlongitude'] = 25.0;
        queryParams['maxlongitude'] = 45.0;
        break;
      case 'usa':
        queryParams['minlatitude'] = 24.0;
        queryParams['maxlatitude'] = 50.0;
        queryParams['minlongitude'] = -125.0;
        queryParams['maxlongitude'] = -66.0;
        break;
      case 'japan':
        queryParams['minlatitude'] = 30.0;
        queryParams['maxlatitude'] = 46.0;
        queryParams['minlongitude'] = 129.0;
        queryParams['maxlongitude'] = 146.0;
        break;
      case 'italy':
        queryParams['minlatitude'] = 36.0;
        queryParams['maxlatitude'] = 47.0;
        queryParams['minlongitude'] = 6.0;
        queryParams['maxlongitude'] = 19.0;
        break;
      case 'greece':
        queryParams['minlatitude'] = 34.0;
        queryParams['maxlatitude'] = 42.0;
        queryParams['minlongitude'] = 19.0;
        queryParams['maxlongitude'] = 30.0;
        break;
      case 'chile':
        queryParams['minlatitude'] = -56.0;
        queryParams['maxlatitude'] = -17.0;
        queryParams['minlongitude'] = -76.0;
        queryParams['maxlongitude'] = -66.0;
        break;
      case 'indonesia':
        queryParams['minlatitude'] = -11.0;
        queryParams['maxlatitude'] = 6.0;
        queryParams['minlongitude'] = 95.0;
        queryParams['maxlongitude'] = 141.0;
        break;
      case 'india':
        queryParams['minlatitude'] = 6.0;
        queryParams['maxlatitude'] = 37.0;
        queryParams['minlongitude'] = 68.0;
        queryParams['maxlongitude'] = 97.0;
        break;
      case 'afghanistan':
        queryParams['minlatitude'] = 29.0;
        queryParams['maxlatitude'] = 38.0;
        queryParams['minlongitude'] = 60.0;
        queryParams['maxlongitude'] = 75.0;
        break;
      case 'peru':
        queryParams['minlatitude'] = -18.0;
        queryParams['maxlatitude'] = 0.0;
        queryParams['minlongitude'] = -81.0;
        queryParams['maxlongitude'] = -68.0;
        break;
    }
  }
}

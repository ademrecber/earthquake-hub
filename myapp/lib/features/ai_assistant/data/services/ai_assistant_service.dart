import 'dart:math';
import '../../../../core/premium/premium_manager.dart';

/// AI Assistant Service - Akıllı rehber sistemi
/// PROJECT_PLAN.md: Premium Features - Akıllı Asistan
class AIAssistantService {
  
  /// Konum bazlı deprem risk analizi
  static Future<Map<String, dynamic>> analyzeEarthquakeRisk({
    required double latitude,
    required longitude,
    required String locationName,
  }) async {
    if (!PremiumManager.instance.isPremium) {
      throw Exception('AI asistan premium özelliğidir');
    }
    
    await Future.delayed(const Duration(seconds: 1)); // Simulated AI processing
    
    final riskLevel = _calculateRiskLevel(latitude, longitude);
    final recommendations = _generateRecommendations(riskLevel, locationName);
    final preparednessScore = _calculatePreparednessScore();
    
    return {
      'riskLevel': riskLevel,
      'riskScore': _getRiskScore(riskLevel),
      'recommendations': recommendations,
      'preparednessScore': preparednessScore,
      'lastAnalysis': DateTime.now().toIso8601String(),
      'locationName': locationName,
      'coordinates': {'lat': latitude, 'lng': longitude},
    };
  }
  
  /// Kişiselleştirilmiş güvenlik önerileri
  static Future<List<String>> getPersonalizedSafetyTips({
    required String riskLevel,
    required String locationName,
    required int familySize,
  }) async {
    if (!PremiumManager.instance.isPremium) return [];
    
    await Future.delayed(const Duration(milliseconds: 500));
    
    final tips = <String>[];
    
    // Risk seviyesine göre öneriler
    switch (riskLevel.toLowerCase()) {
      case 'yüksek':
        tips.addAll([
          '$locationName bölgesi yüksek risk altında. Acil durum çantanızı hazır tutun.',
          'Evinizdeki mobilyaları sabitleyin ve cam eşyaları güvenli yerlere koyun.',
          'Aile üyelerinizle buluşma noktası belirleyin.',
          'En az 3 günlük su ve yiyecek stoklayın.',
        ]);
        break;
      case 'orta':
        tips.addAll([
          '$locationName için orta seviye hazırlık yapın.',
          'Acil durum planınızı gözden geçirin.',
          'İlk yardım çantanızı kontrol edin.',
        ]);
        break;
      case 'düşük':
        tips.addAll([
          '$locationName düşük riskli ancak hazırlıklı olun.',
          'Temel acil durum malzemelerinizi kontrol edin.',
        ]);
        break;
    }
    
    // Aile büyüklüğüne göre öneriler
    if (familySize > 1) {
      tips.add('$familySize kişilik aileniz için ${familySize * 3} günlük su hazırlayın.');
      tips.add('Her aile üyesi için ayrı acil durum çantası hazırlayın.');
    }
    
    return tips;
  }
  
  /// Akıllı uyarı sistemi
  static Future<Map<String, dynamic>> generateSmartAlert({
    required double magnitude,
    required String location,
    required double distance,
    required String userLocation,
  }) async {
    if (!PremiumManager.instance.isPremium) return {};
    
    await Future.delayed(const Duration(milliseconds: 300));
    
    final urgencyLevel = _calculateUrgencyLevel(magnitude, distance);
    final actionPlan = _generateActionPlan(magnitude, distance, urgencyLevel);
    final estimatedShaking = _estimateShakingIntensity(magnitude, distance);
    
    return {
      'urgencyLevel': urgencyLevel,
      'actionPlan': actionPlan,
      'estimatedShaking': estimatedShaking,
      'shouldEvacuate': distance < 50 && magnitude > 5.5,
      'estimatedArrivalTime': _calculateArrivalTime(distance),
      'safetyInstructions': _getSafetyInstructions(urgencyLevel),
      'nearestSafeArea': _findNearestSafeArea(userLocation),
    };
  }
  
  /// Predictive earthquake warnings (simulated)
  static Future<Map<String, dynamic>> getPredictiveWarning({
    required String locationName,
    required List<Map<String, dynamic>> recentEarthquakes,
  }) async {
    if (!PremiumManager.instance.isPremium) return {};
    
    await Future.delayed(const Duration(seconds: 2)); // Simulated AI analysis
    
    final pattern = _analyzeEarthquakePattern(recentEarthquakes);
    final probability = _calculateProbability(pattern, locationName);
    
    return {
      'predictionConfidence': probability,
      'timeframe': '7-30 gün',
      'expectedMagnitude': '4.0-5.5',
      'recommendation': _getPredictiveRecommendation(probability),
      'patternAnalysis': pattern,
      'lastUpdated': DateTime.now().toIso8601String(),
    };
  }
  
  /// Deprem sonrası AI rehberlik
  static Future<List<String>> getPostEarthquakeGuidance({
    required double magnitude,
    required String location,
    required bool hasInjuries,
    required bool hasStructuralDamage,
  }) async {
    if (!PremiumManager.instance.isPremium) return [];
    
    final guidance = <String>[];
    
    // Temel güvenlik kontrolleri
    guidance.addAll([
      'Sakin kalın ve derin nefes alın.',
      'Kendinizi ve çevrenizdekileri kontrol edin.',
      'Gaz, elektrik ve su vanalarını kapatın.',
    ]);
    
    // Yaralanma durumu
    if (hasInjuries) {
      guidance.addAll([
        'Yaralılar için 112\'yi arayın.',
        'İlk yardım uygulayın ancak ağır yaralıları hareket ettirmeyin.',
        'Kanama varsa temiz bezle baskı uygulayın.',
      ]);
    }
    
    // Yapısal hasar
    if (hasStructuralDamage) {
      guidance.addAll([
        'Binayı derhal terk edin.',
        'Merdivenleri kullanmayın, asansöre binmeyin.',
        'Açık alana çıkın ve binalardan uzak durun.',
      ]);
    }
    
    // Büyüklüğe göre öneriler
    if (magnitude > 6.0) {
      guidance.addAll([
        'Artçı sarsıntılara hazır olun.',
        'Radyo dinleyin, resmi açıklamaları takip edin.',
        'Tsunami riski varsa yüksek yerlere çıkın.',
      ]);
    }
    
    return guidance;
  }
  
  // Private helper methods
  static String _calculateRiskLevel(double lat, double lng) {
    // Türkiye fay hatları simülasyonu
    if ((lat > 40.0 && lat < 41.5) && (lng > 26.0 && lng < 30.0)) {
      return 'Yüksek'; // İstanbul-Marmara
    } else if ((lat > 38.0 && lat < 40.0) && (lng > 35.0 && lng < 40.0)) {
      return 'Yüksek'; // Doğu Anadolu Fayı
    } else if ((lat > 36.0 && lat < 38.0) && (lng > 28.0 && lng < 32.0)) {
      return 'Orta'; // Batı Anadolu
    }
    return 'Düşük';
  }
  
  static int _getRiskScore(String riskLevel) {
    switch (riskLevel) {
      case 'Yüksek': return 85;
      case 'Orta': return 60;
      case 'Düşük': return 30;
      default: return 50;
    }
  }
  
  static List<String> _generateRecommendations(String riskLevel, String location) {
    final recommendations = <String>[];
    
    recommendations.add('$location için $riskLevel risk seviyesi tespit edildi.');
    
    if (riskLevel == 'Yüksek') {
      recommendations.addAll([
        'Acil durum çantanızı hazırlayın',
        'Aile buluşma noktası belirleyin',
        'Bina güçlendirmesi yaptırın',
        'Deprem sigortası yaptırın',
      ]);
    }
    
    return recommendations;
  }
  
  static int _calculatePreparednessScore() {
    return Random().nextInt(40) + 60; // 60-100 arası simulated score
  }
  
  static String _calculateUrgencyLevel(double magnitude, double distance) {
    if (magnitude > 6.0 && distance < 25) return 'Kritik';
    if (magnitude > 5.0 && distance < 50) return 'Yüksek';
    if (magnitude > 4.0 && distance < 100) return 'Orta';
    return 'Düşük';
  }
  
  static List<String> _generateActionPlan(double magnitude, double distance, String urgency) {
    final actions = <String>[];
    
    if (urgency == 'Kritik') {
      actions.addAll([
        'Derhal güvenli bir yere sığının',
        'Çök, kapan, tutun pozisyonu alın',
        'Camlardan ve ağır eşyalardan uzak durun',
      ]);
    } else if (urgency == 'Yüksek') {
      actions.addAll([
        'Hazırlıklı olun, sarsıntı hissedebilirsiniz',
        'Acil durum çantanızı yanınıza alın',
        'Aile üyelerinizi uyarın',
      ]);
    }
    
    return actions;
  }
  
  static String _estimateShakingIntensity(double magnitude, double distance) {
    if (magnitude > 6.0 && distance < 50) return 'Şiddetli';
    if (magnitude > 5.0 && distance < 100) return 'Orta';
    if (magnitude > 4.0 && distance < 200) return 'Hafif';
    return 'Hissedilmeyebilir';
  }
  
  static int _calculateArrivalTime(double distance) {
    // P-wave ve S-wave hızları simülasyonu
    final pWaveSpeed = 6.0; // km/s
    return (distance / pWaveSpeed).round();
  }
  
  static List<String> _getSafetyInstructions(String urgency) {
    switch (urgency) {
      case 'Kritik':
        return [
          'Çök, kapan, tutun',
          'Başınızı koruyun',
          'Sabit bir yere tutunun',
        ];
      case 'Yüksek':
        return [
          'Güvenli bir yer bulun',
          'Ağır eşyalardan uzaklaşın',
          'Kapı çerçevesine yakın durun',
        ];
      default:
        return ['Sakin kalın', 'Durumu izleyin'];
    }
  }
  
  static String _findNearestSafeArea(String location) {
    // Simulated safe area finder
    final safeAreas = [
      'Gülhane Parkı',
      'Maçka Parkı',
      'Emirgan Parkı',
      'Yıldız Parkı',
      'Fenerbahçe Parkı',
    ];
    return safeAreas[Random().nextInt(safeAreas.length)];
  }
  
  static Map<String, dynamic> _analyzeEarthquakePattern(List<Map<String, dynamic>> earthquakes) {
    return {
      'frequency': earthquakes.length,
      'averageMagnitude': earthquakes.isEmpty ? 0 : 
          earthquakes.map((e) => e['magnitude'] ?? 0).reduce((a, b) => a + b) / earthquakes.length,
      'trend': earthquakes.length > 5 ? 'Artan' : 'Normal',
      'lastMajor': earthquakes.isNotEmpty ? earthquakes.first['date'] : null,
    };
  }
  
  static double _calculateProbability(Map<String, dynamic> pattern, String location) {
    final frequency = pattern['frequency'] ?? 0;
    final avgMagnitude = pattern['averageMagnitude'] ?? 0;
    
    // Basit probability hesaplama
    double probability = (frequency * 0.1) + (avgMagnitude * 0.15);
    return probability.clamp(0.0, 1.0);
  }
  
  static String _getPredictiveRecommendation(double probability) {
    if (probability > 0.7) {
      return 'Yüksek olasılık - Acil durum hazırlıklarınızı tamamlayın';
    } else if (probability > 0.4) {
      return 'Orta olasılık - Hazırlıklarınızı gözden geçirin';
    } else {
      return 'Düşük olasılık - Rutin hazırlıkları sürdürün';
    }
  }
}
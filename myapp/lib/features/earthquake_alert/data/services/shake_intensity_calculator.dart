// Shake Intensity Calculator
// Deprem büyüklüğü ve mesafeye göre sarsıntı tahmini yapar
// Deprem Ağı uygulamasındaki gibi profesyonel hesaplama

import '../../domain/entities/earthquake_alert.dart';

enum ShakeIntensity {
  none, // Hissedilmez
  veryLight, // Çok hafif
  light, // Hafif
  moderate, // Orta
  strong, // Güçlü
  veryStrong, // Çok güçlü
  severe, // Şiddetli
  violent, // Çok şiddetli
}

class ShakeIntensityCalculator {
  /// Deprem büyüklüğü ve mesafeye göre sarsıntı tahmini
  static ShakeIntensity calculateShakeIntensity(
    double magnitude,
    double distanceKm,
  ) {
    // Modified Mercalli Intensity (MMI) benzeri hesaplama
    // Deprem büyüklüğü ve mesafeye göre sarsıntı şiddeti
    
    // Sismik dalga zayıflaması (logaritmik)
    final attenuation = 1.0 / (1.0 + (distanceKm / 50.0));
    
    // Etkili büyüklük (mesafe ile zayıflamış)
    final effectiveMagnitude = magnitude * attenuation;
    
    // Sarsıntı şiddeti hesaplama
    if (effectiveMagnitude >= 7.0 || (magnitude >= 6.0 && distanceKm <= 20)) {
      return ShakeIntensity.violent; // Çok şiddetli
    } else if (effectiveMagnitude >= 6.0 || (magnitude >= 5.5 && distanceKm <= 30)) {
      return ShakeIntensity.severe; // Şiddetli
    } else if (effectiveMagnitude >= 5.0 || (magnitude >= 5.0 && distanceKm <= 50)) {
      return ShakeIntensity.veryStrong; // Çok güçlü
    } else if (effectiveMagnitude >= 4.5 || (magnitude >= 4.5 && distanceKm <= 100)) {
      return ShakeIntensity.strong; // Güçlü
    } else if (effectiveMagnitude >= 4.0 || (magnitude >= 4.0 && distanceKm <= 150)) {
      return ShakeIntensity.moderate; // Orta
    } else if (effectiveMagnitude >= 3.5 || (magnitude >= 3.5 && distanceKm <= 200)) {
      return ShakeIntensity.light; // Hafif
    } else if (effectiveMagnitude >= 3.0 || (magnitude >= 3.0 && distanceKm <= 300)) {
      return ShakeIntensity.veryLight; // Çok hafif
    } else {
      return ShakeIntensity.none; // Hissedilmez
    }
  }

  /// Sarsıntı şiddeti açıklama metni
  static String getShakeIntensityText(ShakeIntensity intensity) {
    switch (intensity) {
      case ShakeIntensity.none:
        return 'Hissedilmez';
      case ShakeIntensity.veryLight:
        return 'Çok hafif sarsıntı';
      case ShakeIntensity.light:
        return 'Hafif sarsıntı';
      case ShakeIntensity.moderate:
        return 'Orta şiddette sarsıntı';
      case ShakeIntensity.strong:
        return 'Güçlü sarsıntı';
      case ShakeIntensity.veryStrong:
        return 'Çok güçlü sarsıntı';
      case ShakeIntensity.severe:
        return 'Şiddetli sarsıntı';
      case ShakeIntensity.violent:
        return 'Çok şiddetli sarsıntı';
    }
  }

  /// Alert'ten sarsıntı tahmini al
  static ShakeIntensity getShakeIntensityFromAlert(EarthquakeAlert alert) {
    return calculateShakeIntensity(
      alert.earthquake.magnitude,
      alert.distanceFromUserKm,
    );
  }

  /// Kullanıcı dostu mesaj oluştur
  static String getShakeIntensityMessage(EarthquakeAlert alert) {
    final intensity = getShakeIntensityFromAlert(alert);
    final intensityText = getShakeIntensityText(intensity);
    
    // Mesafe ve bölge bilgisi
    final distanceText = alert.distanceFromUserKm < 1
        ? '${(alert.distanceFromUserKm * 1000).toInt()} metre'
        : '${alert.distanceFromUserKm.toStringAsFixed(1)} km';
    
    final locationText = alert.earthquake.location;
    
    // Sarsıntı tahmini mesajı
    if (intensity == ShakeIntensity.violent || intensity == ShakeIntensity.severe) {
      return '⚠️ $locationText bölgesinde M${alert.earthquake.magnitude.toStringAsFixed(1)} deprem meydana geldi. '
          'Konumunuza yakınlığı nedeniyle $intensityText yaşayacaksınız. '
          'Hemen güvenli alana geçin!';
    } else if (intensity == ShakeIntensity.veryStrong || intensity == ShakeIntensity.strong) {
      return '📍 $locationText bölgesinde M${alert.earthquake.magnitude.toStringAsFixed(1)} deprem meydana geldi. '
          'Konumunuza yakınlığı nedeniyle $intensityText yaşayacaksınız. '
          'Dikkatli olun ve hazırlıklı olun.';
    } else if (intensity == ShakeIntensity.moderate || intensity == ShakeIntensity.light) {
      return 'ℹ️ $locationText bölgesinde M${alert.earthquake.magnitude.toStringAsFixed(1)} deprem meydana geldi. '
          'Konumunuza yakınlığı nedeniyle $intensityText yaşayabilirsiniz.';
    } else {
      return 'ℹ️ $locationText bölgesinde M${alert.earthquake.magnitude.toStringAsFixed(1)} deprem meydana geldi. '
          'Konumunuza uzaklığı nedeniyle ($distanceText) sarsıntı hissedilmeyebilir.';
    }
  }
}


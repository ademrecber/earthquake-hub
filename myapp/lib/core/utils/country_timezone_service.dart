/// Modüler Timezone Servisi - Her ülke için doğru saat dilimi desteği
/// EMSC API her ülkenin yerel saatine göre veri gönderir
class CountryTimezoneService {
  /// Ülke koduna göre UTC offset (saat cinsinden)
  /// Örnek: Türkiye = +3, ABD (Doğu) = -5, Japonya = +9
  static int getUtcOffset(String? countryCode) {
    if (countryCode == null) return 0; // Global için UTC
    
    switch (countryCode.toLowerCase()) {
      // Avrupa
      case 'tr':
      case 'turkey':
        return 3; // UTC+3 (Türkiye)
      case 'gr':
      case 'greece':
        return 2; // UTC+2 (Yunanistan - yaz saati +3)
      case 'it':
      case 'italy':
        return 1; // UTC+1 (İtalya - yaz saati +2)
      
      // Asya
      case 'jp':
      case 'japan':
        return 9; // UTC+9 (Japonya)
      case 'cn':
      case 'china':
        return 8; // UTC+8 (Çin)
      case 'in':
      case 'india':
        return 5; // UTC+5:30 (Hindistan - 5.5 saat)
      case 'id':
      case 'indonesia':
        return 7; // UTC+7 (Endonezya - Batı)
      case 'ph':
      case 'philippines':
        return 8; // UTC+8 (Filipinler)
      case 'ir':
      case 'iran':
        return 3; // UTC+3:30 (İran - 3.5 saat)
      case 'af':
      case 'afghanistan':
        return 4; // UTC+4:30 (Afganistan - 4.5 saat)
      
      // Amerika
      case 'us':
      case 'united states':
        return -5; // UTC-5 (ABD Doğu - yaz saati -4)
      case 'mx':
      case 'mexico':
        return -6; // UTC-6 (Meksika - yaz saati -5)
      case 'cl':
      case 'chile':
        return -3; // UTC-3 (Şili - yaz saati -4)
      
      // Okyanusya
      case 'nz':
      case 'new zealand':
        return 12; // UTC+12 (Yeni Zelanda - yaz saati +13)
      
      default:
        return 0; // Bilinmeyen ülke için UTC
    }
  }
  
  /// Ülke koduna göre yerel saati UTC'ye çevir
  /// EMSC API'ye gönderilecek tarihler için kullanılır
  static DateTime convertLocalToUtc(DateTime localTime, String? countryCode) {
    final offset = getUtcOffset(countryCode);
    return localTime.subtract(Duration(hours: offset));
  }
  
  /// UTC'yi ülke koduna göre yerel saate çevir
  /// API'den gelen verileri göstermek için kullanılır
  static DateTime convertUtcToLocal(DateTime utcTime, String? countryCode) {
    final offset = getUtcOffset(countryCode);
    return utcTime.add(Duration(hours: offset));
  }
  
  /// Ülke koduna göre şu anki yerel saati al
  static DateTime getLocalNow(String? countryCode) {
    final offset = getUtcOffset(countryCode);
    return DateTime.now().toUtc().add(Duration(hours: offset));
  }
  
  /// EMSC API için tarih formatı: YYYY-MM-DDThh:mm:ssZ (UTC, Z suffix GEREKLİ)
  /// CRITICAL: EMSC FDSN API ISO 8601 UTC formatı bekliyor (Z suffix ile)
  static String formatEmscDate(DateTime date, String? countryCode) {
    // EMSC API UTC bekliyor - date zaten UTC olmalı
    // ISO8601 formatından milisaniyeyi kaldır ama Z'yi koru
    final iso = date.toIso8601String();
    final withoutMs = iso.split('.')[0];
    // Z suffix'i yoksa ekle
    return withoutMs.endsWith('Z') ? withoutMs : '${withoutMs}Z';
  }
  
  /// API'den gelen tarihi parse et (EMSC yerel saat formatından UTC'ye)
  static DateTime parseEmscDate(String dateString, String? countryCode) {
    // EMSC API'den gelen tarih ülkenin yerel saatinde
    final parsed = DateTime.tryParse(dateString);
    if (parsed == null) return DateTime.now().toUtc();
    
    // Yerel saatten UTC'ye çevir
    if (countryCode != null) {
      final offset = getUtcOffset(countryCode);
      return parsed.subtract(Duration(hours: offset)).toUtc();
    }
    
    return parsed.toUtc();
  }
}


/// Merkezi zaman utility - tüm zaman hesaplamaları için kullan
/// Bu sayede gelecekte zaman dilimi hataları olmaz
class TimeUtils {
  /// API'den gelen tarihi UTC olarak parse et
  static DateTime parseApiDateTime(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return DateTime.now().toUtc();
    }
    
    final parsed = DateTime.tryParse(dateString);
    if (parsed == null) return DateTime.now().toUtc();
    
    // Eğer Z suffix'i yoksa UTC olarak işaretle
    if (!dateString.endsWith('Z') && !dateString.contains('+')) {
      return DateTime.utc(parsed.year, parsed.month, parsed.day, 
                         parsed.hour, parsed.minute, parsed.second);
    }
    
    return parsed.toUtc();
  }
  
  /// Millisecond timestamp'i UTC olarak parse et
  static DateTime parseTimestamp(int? timestamp) {
    if (timestamp == null) return DateTime.now().toUtc();
    return DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);
  }
  
  /// İki tarih arasındaki farkı hesapla (her zaman UTC kullan)
  static Duration getTimeDifference(DateTime dateTime) {
    final now = DateTime.now().toUtc();
    final target = dateTime.toUtc();
    return now.difference(target);
  }
  
  /// "X dakika/saat/gün önce" formatında string döndür
  static String getTimeAgo(DateTime dateTime) {
    // Enhanced earthquake list item ile aynı yöntem
    final now = DateTime.now().toUtc();
    final earthquakeTime = dateTime.toUtc();
    final difference = now.difference(earthquakeTime);
    
    if (difference.inMinutes < 1) {
      return 'Az önce';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün önce';
    } else {
      return '${dateTime.day}.${dateTime.month}.${dateTime.year}';
    }
  }
  
  /// Depremin yakın zamanda olup olmadığını kontrol et
  static bool isRecent(DateTime dateTime, {int hoursThreshold = 24}) {
    final difference = getTimeDifference(dateTime);
    return difference.inHours <= hoursThreshold;
  }
  
  /// Depremin çok yakın zamanda olup olmadığını kontrol et
  static bool isVeryRecent(DateTime dateTime, {int minutesThreshold = 30}) {
    final difference = getTimeDifference(dateTime);
    return difference.inMinutes <= minutesThreshold;
  }
  
  /// Debug için zaman bilgisi
  static String getDebugTimeInfo(DateTime dateTime) {
    final now = DateTime.now().toUtc();
    final target = dateTime.toUtc();
    final diff = now.difference(target);
    return 'Now: ${now.toString()}, Target: ${target.toString()}, Diff: ${diff.inMinutes}min';
  }
}
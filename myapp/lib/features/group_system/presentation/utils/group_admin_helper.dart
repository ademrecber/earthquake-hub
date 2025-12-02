import '../../domain/entities/family_group.dart';
import '../../../auth/data/services/platform_auth_service.dart';

/// Group Admin Helper - Merkezi admin kontrolü
/// Gelecekte admin özellikleri kolayca eklenebilir
class GroupAdminHelper {
  /// Kullanıcı grup admini mi?
  static bool isAdmin(FamilyGroup group) {
    final currentUserId = PlatformAuthService.userId;
    return currentUserId != null && group.adminId == currentUserId;
  }

  /// Admin özelliklerini kontrol et
  static bool canAccessAdminFeatures(FamilyGroup group) {
    return isAdmin(group);
  }

  /// Davetler tab'ına erişim var mı? (Sadece Admin)
  static bool canAccessInvitesTab(FamilyGroup group) {
    return isAdmin(group);
  }

  /// Admin tab sayısını hesapla
  /// Davetler tab'ı: Sadece Admin gerektirir
  static int getAdminTabCount(FamilyGroup group) {
    // Temel tab'lar: Üyeler, Depremler
    int count = 2;
    // Admin ise: + Davetler
    if (canAccessInvitesTab(group)) {
      count += 1;
    }
    return count;
  }
}


/// Group QR Code Entity - Grup QR kod modeli
/// PROJECT_PLAN.md: Premium Features - QR Kod Tabanlı Grup Sistemi
class GroupQRCode {
  final String groupId;
  final String groupName;
  final String ownerName;
  final String ownerId;
  final int memberCount;
  final DateTime createdAt;
  final DateTime expiryDate;
  final String securityToken;
  final bool isActive;

  const GroupQRCode({
    required this.groupId,
    required this.groupName,
    required this.ownerName,
    required this.ownerId,
    required this.memberCount,
    required this.createdAt,
    required this.expiryDate,
    required this.securityToken,
    this.isActive = true,
  });

  /// QR kod geçerli mi kontrol et
  bool get isValid {
    return isActive && DateTime.now().isBefore(expiryDate);
  }

  /// QR kod string'i oluştur
  String get qrCodeData {
    return 'earthquake_hub://join_group?'
        'groupId=$groupId&'
        'token=$securityToken&'
        'owner=$ownerId&'
        'expires=${expiryDate.millisecondsSinceEpoch}';
  }

  /// Kalan süre (gün)
  int get remainingDays {
    if (!isValid) return 0;
    return expiryDate.difference(DateTime.now()).inDays;
  }

  /// JSON'a çevir
  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'groupName': groupName,
      'ownerName': ownerName,
      'ownerId': ownerId,
      'memberCount': memberCount,
      'createdAt': createdAt.toIso8601String(),
      'expiryDate': expiryDate.toIso8601String(),
      'securityToken': securityToken,
      'isActive': isActive,
    };
  }

  /// JSON'dan oluştur
  factory GroupQRCode.fromJson(Map<String, dynamic> json) {
    return GroupQRCode(
      groupId: json['groupId'],
      groupName: json['groupName'],
      ownerName: json['ownerName'],
      ownerId: json['ownerId'],
      memberCount: json['memberCount'],
      createdAt: DateTime.parse(json['createdAt']),
      expiryDate: DateTime.parse(json['expiryDate']),
      securityToken: json['securityToken'],
      isActive: json['isActive'] ?? true,
    );
  }

  /// QR string'den parse et
  static GroupQRCode? fromQRString(String qrData) {
    try {
      final uri = Uri.parse(qrData);
      if (uri.scheme != 'earthquake_hub' || uri.host != 'join_group') {
        return null;
      }

      final params = uri.queryParameters;
      final expiryTimestamp = int.tryParse(params['expires'] ?? '');
      if (expiryTimestamp == null) return null;

      return GroupQRCode(
        groupId: params['groupId'] ?? '',
        groupName: 'Grup', // Gerçek isim service'den alınacak
        ownerName: 'Sahip', // Gerçek isim service'den alınacak
        ownerId: params['owner'] ?? '',
        memberCount: 0, // Service'den alınacak
        createdAt: DateTime.now(),
        expiryDate: DateTime.fromMillisecondsSinceEpoch(expiryTimestamp),
        securityToken: params['token'] ?? '',
      );
    } catch (e) {
      return null;
    }
  }

  GroupQRCode copyWith({
    String? groupId,
    String? groupName,
    String? ownerName,
    String? ownerId,
    int? memberCount,
    DateTime? createdAt,
    DateTime? expiryDate,
    String? securityToken,
    bool? isActive,
  }) {
    return GroupQRCode(
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      ownerName: ownerName ?? this.ownerName,
      ownerId: ownerId ?? this.ownerId,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt ?? this.createdAt,
      expiryDate: expiryDate ?? this.expiryDate,
      securityToken: securityToken ?? this.securityToken,
      isActive: isActive ?? this.isActive,
    );
  }
}
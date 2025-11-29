/// Subscription Entity - Premium Membership Model
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class SubscriptionEntity {
  final String id;
  final String userId;
  final SubscriptionType type;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime endDate;
  final double price;
  final String currency;
  final String platform;
  final String? transactionId;
  final bool isActive;
  final DateTime? cancelledAt;
  final int gracePeriodDays;
  
  const SubscriptionEntity({
    required this.id,
    required this.userId,
    required this.type,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.price,
    required this.currency,
    required this.platform,
    this.transactionId,
    required this.isActive,
    this.cancelledAt,
    this.gracePeriodDays = 7,
  });
  
  bool get isValid {
    if (!isActive) return false;
    final now = DateTime.now();
    if (status == SubscriptionStatus.expired && gracePeriodDays > 0) {
      final graceEndDate = endDate.add(Duration(days: gracePeriodDays));
      return now.isBefore(graceEndDate);
    }
    return now.isBefore(endDate) && status == SubscriptionStatus.active;
  }
  
  int get remainingDays {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays;
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type.name,
      'status': status.name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'price': price,
      'currency': currency,
      'platform': platform,
      'transactionId': transactionId,
      'isActive': isActive,
      'cancelledAt': cancelledAt?.toIso8601String(),
      'gracePeriodDays': gracePeriodDays,
    };
  }
  
  factory SubscriptionEntity.fromJson(Map<String, dynamic> json) {
    return SubscriptionEntity(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      type: SubscriptionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => SubscriptionType.monthly,
      ),
      status: SubscriptionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => SubscriptionStatus.inactive,
      ),
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      price: (json['price'] ?? 0.0).toDouble(),
      currency: json['currency'] ?? 'TRY',
      platform: json['platform'] ?? 'unknown',
      transactionId: json['transactionId'],
      isActive: json['isActive'] ?? false,
      cancelledAt: json['cancelledAt'] != null 
          ? DateTime.parse(json['cancelledAt']) 
          : null,
      gracePeriodDays: json['gracePeriodDays'] ?? 7,
    );
  }
  
  SubscriptionEntity copyWith({
    String? id,
    String? userId,
    SubscriptionType? type,
    SubscriptionStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    double? price,
    String? currency,
    String? platform,
    String? transactionId,
    bool? isActive,
    DateTime? cancelledAt,
    int? gracePeriodDays,
  }) {
    return SubscriptionEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      platform: platform ?? this.platform,
      transactionId: transactionId ?? this.transactionId,
      isActive: isActive ?? this.isActive,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      gracePeriodDays: gracePeriodDays ?? this.gracePeriodDays,
    );
  }
}

enum SubscriptionType {
  monthly,
  yearly,
  lifetime,
}

enum SubscriptionStatus {
  inactive,
  active,
  expired,
  cancelled,
  paused,
  pending,
}
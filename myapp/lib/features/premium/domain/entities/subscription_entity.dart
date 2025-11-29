class SubscriptionEntity {
  final String id;
  final String userId;
  final SubscriptionType type;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime endDate;
  final double price;
  final String currency;
  final bool isActive;

  const SubscriptionEntity({
    required this.id,
    required this.userId,
    required this.type,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.price,
    required this.currency,
    required this.isActive,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'type': type.name,
    'status': status.name,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'price': price,
    'currency': currency,
    'isActive': isActive,
  };

  factory SubscriptionEntity.fromJson(Map<String, dynamic> json) => SubscriptionEntity(
    id: json['id'],
    userId: json['userId'],
    type: SubscriptionType.values.byName(json['type']),
    status: SubscriptionStatus.values.byName(json['status']),
    startDate: DateTime.parse(json['startDate']),
    endDate: DateTime.parse(json['endDate']),
    price: json['price'].toDouble(),
    currency: json['currency'],
    isActive: json['isActive'],
  );
}

enum SubscriptionType {
  free,
  premium,
  premiumPlus,
}

enum SubscriptionStatus {
  active,
  expired,
  cancelled,
  pending,
}

extension SubscriptionTypeExtension on SubscriptionType {
  String get displayName {
    switch (this) {
      case SubscriptionType.free:
        return 'Ücretsiz';
      case SubscriptionType.premium:
        return 'Premium';
      case SubscriptionType.premiumPlus:
        return 'Premium Plus';
    }
  }

  int get locationLimit {
    switch (this) {
      case SubscriptionType.free:
        return 2;
      case SubscriptionType.premium:
        return 10;
      case SubscriptionType.premiumPlus:
        return -1; // Unlimited
    }
  }

  double get monthlyPrice {
    switch (this) {
      case SubscriptionType.free:
        return 0.0;
      case SubscriptionType.premium:
        return 10.0;
      case SubscriptionType.premiumPlus:
        return 20.0;
    }
  }
}
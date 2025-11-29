/// Subscription Domain Entity
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class Subscription {
  final String id;
  final String userId;
  final SubscriptionType type;
  final SubscriptionStatus status;
  final DateTime startDate;
  final DateTime endDate;
  final double price;
  final String currency;
  final bool isActive;
  final int remainingDays;
  
  const Subscription({
    required this.id,
    required this.userId,
    required this.type,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.price,
    required this.currency,
    required this.isActive,
    required this.remainingDays,
  });
  
  bool get isValid => isActive && DateTime.now().isBefore(endDate);
  bool get isExpired => DateTime.now().isAfter(endDate);
  bool get isExpiringSoon => remainingDays <= 7 && remainingDays > 0;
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
}
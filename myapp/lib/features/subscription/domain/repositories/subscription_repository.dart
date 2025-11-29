import '../entities/subscription.dart';

/// Subscription Repository Interface
/// PROJECT_PLAN.md: Premium Features - Subscription Module
abstract class SubscriptionRepository {
  Future<bool> purchaseSubscription(SubscriptionType type);
  Future<bool> cancelSubscription();
  Future<Subscription?> getCurrentSubscription();
  Future<bool> validateSubscription();
  Future<List<Subscription>> getSubscriptionHistory();
}
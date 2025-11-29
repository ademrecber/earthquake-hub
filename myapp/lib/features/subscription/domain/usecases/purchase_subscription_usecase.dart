import '../entities/subscription.dart';
import '../repositories/subscription_repository.dart';

/// Purchase Subscription Use Case
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class PurchaseSubscriptionUseCase {
  final SubscriptionRepository repository;
  
  const PurchaseSubscriptionUseCase(this.repository);
  
  Future<bool> call(SubscriptionType type) async {
    return await repository.purchaseSubscription(type);
  }
}
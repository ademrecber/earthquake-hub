import '../entities/subscription.dart';
import '../repositories/subscription_repository.dart';

/// Get Current Subscription Use Case
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class GetSubscriptionUseCase {
  final SubscriptionRepository repository;
  
  const GetSubscriptionUseCase(this.repository);
  
  Future<Subscription?> call() async {
    return await repository.getCurrentSubscription();
  }
}
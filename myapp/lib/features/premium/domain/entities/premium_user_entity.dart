import 'package:equatable/equatable.dart';

class PremiumUserEntity extends Equatable {
  final bool isPremium;
  final DateTime? subscriptionDate;
  final DateTime? expiryDate;
  final String? subscriptionType;
  final List<String> premiumFeatures;

  const PremiumUserEntity({
    required this.isPremium,
    this.subscriptionDate,
    this.expiryDate,
    this.subscriptionType,
    this.premiumFeatures = const [],
  });

  @override
  List<Object?> get props => [
        isPremium,
        subscriptionDate,
        expiryDate,
        subscriptionType,
        premiumFeatures,
      ];
}
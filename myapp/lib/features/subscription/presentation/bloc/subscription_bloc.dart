import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/usecases/purchase_subscription_usecase.dart';
import '../../domain/usecases/get_subscription_usecase.dart';

/// Subscription BLoC - Premium üyelik state management
/// PROJECT_PLAN.md: Premium Features - Subscription Module
class SubscriptionBloc extends Bloc<SubscriptionEvent, SubscriptionState> {
  final PurchaseSubscriptionUseCase purchaseUseCase;
  final GetSubscriptionUseCase getUseCase;
  
  SubscriptionBloc({
    required this.purchaseUseCase,
    required this.getUseCase,
  }) : super(SubscriptionInitial()) {
    on<LoadSubscription>(_onLoadSubscription);
    on<PurchaseSubscription>(_onPurchaseSubscription);
    on<CancelSubscription>(_onCancelSubscription);
  }
  
  Future<void> _onLoadSubscription(
    LoadSubscription event,
    Emitter<SubscriptionState> emit,
  ) async {
    emit(SubscriptionLoading());
    try {
      final subscription = await getUseCase();
      if (subscription != null) {
        emit(SubscriptionLoaded(subscription));
      } else {
        emit(SubscriptionNotFound());
      }
    } catch (e) {
      emit(SubscriptionError(e.toString()));
    }
  }
  
  Future<void> _onPurchaseSubscription(
    PurchaseSubscription event,
    Emitter<SubscriptionState> emit,
  ) async {
    emit(SubscriptionPurchasing());
    try {
      final success = await purchaseUseCase(event.type);
      if (success) {
        final subscription = await getUseCase();
        if (subscription != null) {
          emit(SubscriptionPurchased(subscription));
        }
      } else {
        emit(const SubscriptionError('Satın alma başarısız'));
      }
    } catch (e) {
      emit(SubscriptionError(e.toString()));
    }
  }
  
  Future<void> _onCancelSubscription(
    CancelSubscription event,
    Emitter<SubscriptionState> emit,
  ) async {
    emit(SubscriptionLoading());
    try {
      // Cancel logic will be implemented
      emit(SubscriptionCancelled());
    } catch (e) {
      emit(SubscriptionError(e.toString()));
    }
  }
}

// Events
abstract class SubscriptionEvent {}

class LoadSubscription extends SubscriptionEvent {}

class PurchaseSubscription extends SubscriptionEvent {
  final SubscriptionType type;
  PurchaseSubscription(this.type);
}

class CancelSubscription extends SubscriptionEvent {}

// States
abstract class SubscriptionState {
  const SubscriptionState();
}

class SubscriptionInitial extends SubscriptionState {}

class SubscriptionLoading extends SubscriptionState {}

class SubscriptionPurchasing extends SubscriptionState {}

class SubscriptionLoaded extends SubscriptionState {
  final Subscription subscription;
  const SubscriptionLoaded(this.subscription);
}

class SubscriptionPurchased extends SubscriptionState {
  final Subscription subscription;
  const SubscriptionPurchased(this.subscription);
}

class SubscriptionNotFound extends SubscriptionState {}

class SubscriptionCancelled extends SubscriptionState {}

class SubscriptionError extends SubscriptionState {
  final String message;
  const SubscriptionError(this.message);
}
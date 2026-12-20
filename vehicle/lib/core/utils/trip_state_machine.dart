import '../../models/trip_model.dart';

/// Enforces the sequential Developer 2 trip lifecycle:
/// JOURNEY_STARTED > AT_PICKUP > LOADING > PICKUP_COMPLETED >
/// EN_ROUTE_TO_FSTP > AT_FSTP > PAYMENT_PENDING > PAYMENT_SUCCESS > COMPLETED.
class TripStateMachine {
  TripStateMachine._();

  static const Map<TripStatus, List<TripStatus>> _allowedNext = {
    TripStatus.journeyStarted: [
      TripStatus.atPickup,
      TripStatus.pickupCompleted,
      TripStatus.enRouteToFstp,
    ],
    TripStatus.atPickup: [TripStatus.loading, TripStatus.enRouteToFstp],
    TripStatus.loading: [TripStatus.pickupCompleted, TripStatus.enRouteToFstp],
    TripStatus.pickupCompleted: [TripStatus.enRouteToFstp],
    TripStatus.enRouteToFstp: [TripStatus.atFstp],
    TripStatus.atFstp: [TripStatus.paymentPending, TripStatus.paymentSuccess],
    TripStatus.paymentPending: [
      TripStatus.paymentSuccess,
      TripStatus.paymentFailed,
    ],
    TripStatus.paymentFailed: [
      TripStatus.paymentPending,
      TripStatus.paymentSuccess,
    ],
    TripStatus.paymentSuccess: [TripStatus.completed],
    TripStatus.completed: [],
  };

  static bool canTransition(TripStatus current, TripStatus next) {
    return _allowedNext[current]?.contains(next) ?? false;
  }

  static String? validateTransition(TripModel trip, TripStatus next) {
    if (next == TripStatus.completed && !trip.isPaid) {
      return 'End Trip is locked until payment is confirmed (Paid).';
    }
    if (!canTransition(trip.status, next)) {
      return 'Cannot move from ${trip.status.label} to ${next.label}.';
    }
    return null;
  }

  static TripModel applyTransition(
    TripModel trip,
    TripStatus next, {
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    return trip.copyWith(
      status: next,
      startedAt: trip.startedAt ?? ts,
      completedAt: next == TripStatus.completed ? ts : trip.completedAt,
    );
  }
}

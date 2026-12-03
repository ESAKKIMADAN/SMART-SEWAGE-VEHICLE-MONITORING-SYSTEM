import '../../models/trip_model.dart';

/// Pure validation & transition engine for the 7-stage trip lifecycle.
class TripStateMachine {
  TripStateMachine._();

  static const Map<TripStatus, TripStatus> _nextStage = {
    TripStatus.assigned: TripStatus.started,
    TripStatus.started: TripStatus.collectionCompleted,
    TripStatus.collectionCompleted: TripStatus.inTransit,
    TripStatus.inTransit: TripStatus.disposalPending,
    TripStatus.disposalPending: TripStatus.completed,
  };

  static const Map<TripStatus, int> _progressByStage = {
    TripStatus.assigned: 0,
    TripStatus.started: 15,
    TripStatus.collectionCompleted: 40,
    TripStatus.inTransit: 65,
    TripStatus.disposalPending: 85,
    TripStatus.completed: 100,
    TripStatus.cancelled: 0,
  };

  /// Returns the next sequential stage for an ongoing trip, or null if terminal.
  static TripStatus? nextStageFor(TripStatus current) => _nextStage[current];

  /// Returns true if transitioning from [from] to [to] is valid.
  static bool canTransition(TripStatus from, TripStatus to) {
    if (from == TripStatus.completed || from == TripStatus.cancelled) {
      return false;
    }
    if (to == TripStatus.cancelled) return true;
    return _nextStage[from] == to;
  }

  /// Validates whether [trip] can move to [targetStatus]. Returns null if valid,
  /// or an actionable error message if blocked.
  static String? validateTransition(
    TripModel trip,
    TripStatus targetStatus, {
    bool allowCompletionWithoutPhotoOverride = false,
    String overrideReason = '',
  }) {
    if (!canTransition(trip.status, targetStatus)) {
      return 'Cannot transition from ${trip.status.label} to ${targetStatus.label}.';
    }
    if (targetStatus == TripStatus.completed &&
        !trip.hasDisposalPhoto &&
        !trip.mlVerified &&
        !allowCompletionWithoutPhotoOverride) {
      return 'Scan vehicle & number plate via live ML scanner before completing the trip.';
    }
    if (targetStatus == TripStatus.completed &&
        !trip.hasDisposalPhoto &&
        !trip.mlVerified &&
        allowCompletionWithoutPhotoOverride &&
        overrideReason.trim().length < 5) {
      return 'Provide a brief reason (at least 5 characters) when completing without live verification.';
    }
    return null;
  }

  /// Applies a validated transition and updates timestamps & progress percent.
  static TripModel applyTransition(
    TripModel trip,
    TripStatus targetStatus, {
    DateTime? now,
    bool allowCompletionWithoutPhotoOverride = false,
    String overrideReason = '',
  }) {
    final error = validateTransition(
      trip,
      targetStatus,
      allowCompletionWithoutPhotoOverride: allowCompletionWithoutPhotoOverride,
      overrideReason: overrideReason,
    );
    if (error != null) {
      throw StateError(error);
    }

    final timestamp = now ?? DateTime.now();
    return trip.copyWith(
      status: targetStatus,
      progressPercent: _progressByStage[targetStatus] ?? trip.progressPercent,
      startedAt: targetStatus == TripStatus.started
          ? (trip.startedAt ?? timestamp)
          : trip.startedAt,
      completedAt: targetStatus == TripStatus.completed
          ? timestamp
          : trip.completedAt,
      verificationRemarks: allowCompletionWithoutPhotoOverride &&
              !trip.hasDisposalPhoto &&
              overrideReason.trim().isNotEmpty
          ? 'Driver completion override: ${overrideReason.trim()}'
          : trip.verificationRemarks,
    );
  }
}

import '../../models/alert_model.dart';
import '../../models/driver_model.dart';
import '../../models/trip_model.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/status_badge.dart';

/// Shared date/time formatting and status-to-badge mapping helpers.
class AppFormatters {
  AppFormatters._();

  static String formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d-$m-${date.year}';
  }

  static String formatDateTime(DateTime dt) {
    final d = formatDate(dt);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d $hh:$mm';
  }

  static BadgeTone vehicleStatusTone(VehicleStatus status) => switch (status) {
        VehicleStatus.available => BadgeTone.success,
        VehicleStatus.assigned => BadgeTone.info,
        VehicleStatus.onTrip => BadgeTone.warning,
        VehicleStatus.maintenance => BadgeTone.critical,
        VehicleStatus.inactive => BadgeTone.neutral,
      };

  static BadgeTone driverStatusTone(DriverEmploymentStatus status) =>
      switch (status) {
        DriverEmploymentStatus.active => BadgeTone.success,
        DriverEmploymentStatus.onLeave => BadgeTone.warning,
        DriverEmploymentStatus.suspended => BadgeTone.critical,
        DriverEmploymentStatus.inactive => BadgeTone.neutral,
      };

  static BadgeTone tripStatusTone(TripStatus status) => switch (status) {
        TripStatus.assigned => BadgeTone.info,
        TripStatus.started => BadgeTone.info,
        TripStatus.collectionCompleted => BadgeTone.warning,
        TripStatus.inTransit => BadgeTone.warning,
        TripStatus.disposalPending => BadgeTone.warning,
        TripStatus.completed => BadgeTone.success,
        TripStatus.cancelled => BadgeTone.neutral,
      };

  static BadgeTone verificationTone(DisposalVerificationStatus status) =>
      switch (status) {
        DisposalVerificationStatus.pending => BadgeTone.warning,
        DisposalVerificationStatus.approved => BadgeTone.success,
        DisposalVerificationStatus.rejected => BadgeTone.critical,
      };

  static BadgeTone alertSeverityTone(AlertSeverity severity) =>
      switch (severity) {
        AlertSeverity.critical => BadgeTone.critical,
        AlertSeverity.warning => BadgeTone.warning,
        AlertSeverity.information => BadgeTone.info,
      };
}

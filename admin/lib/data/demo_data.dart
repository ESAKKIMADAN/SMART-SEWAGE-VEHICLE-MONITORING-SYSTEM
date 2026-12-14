import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Realistic local demonstration dataset for initial UI development.
/// Includes 40 vehicles, 10 owners, 32 drivers, 5 authorised disposal points,
/// 24 trips, and 12 alerts.
class DemoData {
  DemoData._();

  static const List<String> _ownerNames = [
    'Murugan Sanitation Services',
    'Maraimalai Nagar CleanFleet (Sample)',
    'Sri Lakshmi Septic Tankers',
    'Maraimalai Nagar Enviro Care (Sample)',
    'Chengalpattu Vacuum Tankers (Sample)',
    'Bharath Civic Solutions',
    'Velavan Waste Logistics',
    'Kaveri Sanitation & Co',
    'Pandian Eco Tankers',
    'Aravind Civic Fleet',
  ];

  static const List<String> _driverNames = [
    'Karthik Raja',
    'Senthil Nathan',
    'Muthu Kumar',
    'Vigneshwaran S',
    'Prakash Raj',
    'Ramesh Babu',
    'Arjun Pandian',
    'Dinesh Vel',
    'Saravanan M',
    'Suresh Kannan',
    'Balaji K',
    'Manikandan P',
    'Ganesan R',
    'Selvamani T',
    'Thangapandi V',
    'Jeyakumar N',
    'Anandhan S',
    'Kannan M',
    'Rajeshwaran D',
    'Pandi Durai',
    'Elango R',
    'Subramanian K',
    'Vinoth Kumar',
    'Maheshwaran B',
    'Nagarajan C',
    'Perumal S',
    'Kalimuthu A',
    'Harishankar L',
    'Sakthivel G',
    'Deepak Raj',
    'Yuvaraj M',
    'Govindhan R',
  ];

  static const List<String> _collectionZones = [
    'Service Zone 1 - Maraimalai Nagar Central',
    'Service Zone 2 - Maraimalai Nagar East',
    'Service Zone 3 - Maraimalai Nagar West',
    'Service Zone 4 - Kattankulathur Road',
    'Service Zone 5 - Potheri Approach',
    'Service Zone 6 - Guduvancheri Approach',
    'Service Zone 7 - Singaperumal Koil Road',
    'Service Zone 8 - NH-32 Service Area',
    'Service Zone 9 - Railway Station Area',
    'Service Zone 10 - Industrial Area',
    'Service Zone 11 - Kattankulathur',
    'Service Zone 12 - Nearby Service Area',
  ];

  static List<OwnerModel> buildOwners(String panchayatId) {
    return List.generate(_ownerNames.length, (i) {
      final num = i + 1;
      return OwnerModel(
        id: 'own-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        name: _ownerNames[i],
        mobileNumber: '+91 98421 ${10100 + i * 37}',
        email: 'contact$num@sanitationfleet.example',
        address: 'Maraimalai Nagar service area, Chengalpattu',
        registrationDetails: 'TN-PANCH-REG-2024-${100 + num}',
        isActive: i != 9,
      );
    });
  }

  static List<DriverModel> buildDrivers(String panchayatId) {
    final now = DateTime(2026, 11, 30);
    return List.generate(_driverNames.length, (i) {
      final num = i + 1;
      final DriverEmploymentStatus empStatus;
      if (i < 26) {
        empStatus = DriverEmploymentStatus.active;
      } else if (i < 29) {
        empStatus = DriverEmploymentStatus.onLeave;
      } else if (i == 29) {
        empStatus = DriverEmploymentStatus.suspended;
      } else {
        empStatus = DriverEmploymentStatus.inactive;
      }

      final hasVehicle = i < 28;
      final vehicleNumber = hasVehicle
          ? 'TN-19-SV-${(1001 + i).toString().padLeft(4, '0')}'
          : null;

      return DriverModel(
        id: 'drv-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        name: _driverNames[i],
        mobileNumber: '+91 97890 ${20100 + i * 41}',
        email: 'driver$num@maraimalainagar.example',
        licenceNumber: 'TN19 201900${1200 + i}',
        licenceExpiry: now.add(Duration(days: 60 + i * 25)),
        assignedVehicleId:
            hasVehicle ? 'veh-${num.toString().padLeft(3, '0')}' : null,
        assignedVehicleNumber: vehicleNumber,
        employmentStatus: empStatus,
      );
    });
  }

  static List<VehicleModel> buildVehicles(String panchayatId) {
    final now = DateTime.now();
    const vehicleTypes = [
      'Vacuum Suction Tanker',
      'Heavy Desludging Truck',
      'Mini Septic Tanker',
      'Jetting & Suction Unit',
    ];
    const capacities = [5000, 8000, 3000, 6000];

    return List.generate(40, (i) {
      final num = i + 1;
      final ownerIndex = i % _ownerNames.length;
      final hasDriver = i < 28;

      final VehicleStatus status;
      if (i < 16) {
        status = VehicleStatus.available;
      } else if (i < 22) {
        status = VehicleStatus.assigned;
      } else if (i < 31) {
        status = VehicleStatus.onTrip;
      } else if (i < 36) {
        status = VehicleStatus.maintenance;
      } else {
        status = VehicleStatus.inactive;
      }

      return VehicleModel(
        id: 'veh-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        registrationNumber: 'TN-19-SV-${(1001 + i).toString().padLeft(4, '0')}',
        vehicleType: vehicleTypes[i % vehicleTypes.length],
        capacityLitres: capacities[i % capacities.length],
        ownerId: 'own-${(ownerIndex + 1).toString().padLeft(3, '0')}',
        ownerName: _ownerNames[ownerIndex],
        ownerPhone: '984201${(1000 + ownerIndex).toString()}',
        ownerEmail: 'contact${ownerIndex + 1}@example.test',
        ownerAddress: 'Maraimalai Nagar service area, Chengalpattu',
        driverName: hasDriver ? _driverNames[i] : '',
        driverPhone: hasDriver ? '978902${(1000 + i).toString()}' : '',
        parkingLocation: 'Maraimalai Nagar vehicle yard',
        assignedDriverId:
            hasDriver ? 'drv-${num.toString().padLeft(3, '0')}' : null,
        assignedDriverName: hasDriver ? _driverNames[i] : null,
        insuranceExpiry: now.add(Duration(days: 30 + (i * 17) % 365)),
        fitnessExpiry: now.add(Duration(days: 15 + (i * 23) % 365)),
        status: status,
        lastKnownLat: i == 22 ? 12.8004 : 12.7900 + (i % 8) * 0.0035,
        lastKnownLng: i == 22 ? 80.0234 : 80.0200 + (i % 7) * 0.0038,
        lastLocationUpdate: now.subtract(Duration(minutes: (i * 3) % 55)),
        passwordResetRequired: true,
      );
    });
  }

  static List<DisposalLocationModel> buildDisposalLocations(
      String panchayatId) {
    return [
      DisposalLocationModel(
        id: 'disp-001',
        panchayatId: panchayatId,
        name: 'Sample Disposal Site - Maraimalai Nagar Central',
        address: 'Illustrative service-area location, Maraimalai Nagar',
        latitude: 12.8000,
        longitude: 80.0230,
        geofenceRadiusMeters: 150,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543210',
        isOperational: true,
        instructions:
            'Sample site only. Confirm the authorised facility and operating instructions before use.',
        loginId: 'FSTP-MMN-001',
        passwordResetRequired: true,
      ),
      DisposalLocationModel(
        id: 'disp-002',
        panchayatId: panchayatId,
        name: 'Sample Disposal Site - Kattankulathur Road',
        address: 'Illustrative nearby service-area location, Chengalpattu',
        latitude: 12.8080,
        longitude: 80.0360,
        geofenceRadiusMeters: 200,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543211',
        isOperational: true,
        instructions:
            'Sample site only. Confirm authorisation and operator requirements before use.',
        loginId: 'FSTP-MMN-002',
        passwordResetRequired: true,
      ),
      DisposalLocationModel(
        id: 'disp-003',
        panchayatId: panchayatId,
        name: 'Sample Disposal Site - Potheri Approach',
        address: 'Illustrative nearby service-area location, Chengalpattu',
        latitude: 12.7850,
        longitude: 80.0350,
        geofenceRadiusMeters: 120,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543212',
        isOperational: true,
        instructions:
            'Sample site only. Confirm opening hours and discharge procedure before use.',
        loginId: 'FSTP-MMN-003',
        passwordResetRequired: true,
      ),
      DisposalLocationModel(
        id: 'disp-004',
        panchayatId: panchayatId,
        name: 'Sample Disposal Site - Guduvancheri Approach',
        address: 'Illustrative nearby service-area location, Chengalpattu',
        latitude: 12.7910,
        longitude: 80.0120,
        geofenceRadiusMeters: 175,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543213',
        isOperational: true,
        instructions: 'Sample site only. Verify waste acceptance before use.',
        loginId: 'FSTP-MMN-004',
        passwordResetRequired: true,
      ),
      DisposalLocationModel(
        id: 'disp-005',
        panchayatId: panchayatId,
        name: 'Sample Disposal Site - Singaperumal Koil Road',
        address: 'Illustrative nearby service-area location, Chengalpattu',
        latitude: 12.8140,
        longitude: 80.0180,
        geofenceRadiusMeters: 150,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543214',
        isOperational: false,
        instructions:
            'Sample site marked inactive. Confirm status with the local authority.',
        loginId: 'FSTP-MMN-005',
        passwordResetRequired: true,
      ),
    ];
  }

  static List<TripModel> buildTrips(String panchayatId) {
    final base = DateTime.now();
    final locations = buildDisposalLocations(panchayatId);
    const statuses = [
      TripStatus.inTransit,
      TripStatus.started,
      TripStatus.collectionCompleted,
      TripStatus.disposalPending,
      TripStatus.assigned,
      TripStatus.inTransit,
      TripStatus.disposalPending,
      TripStatus.started,
      TripStatus.assigned,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.cancelled,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
      TripStatus.completed,
    ];

    return List.generate(statuses.length, (i) {
      final num = i + 1;
      final status = statuses[i];
      final vehIndex = (22 + i) % 31;
      final drvIndex = vehIndex % 26;
      final disp = locations[i % 4];
      final scheduled = base.subtract(Duration(hours: i * 2));
      final started = status == TripStatus.assigned
          ? null
          : scheduled.add(const Duration(minutes: 15));
      final completed = status == TripStatus.completed
          ? scheduled.add(const Duration(hours: 1, minutes: 40))
          : null;

      final progress = switch (status) {
        TripStatus.assigned => 10,
        TripStatus.started => 25,
        TripStatus.collectionCompleted => 50,
        TripStatus.inTransit => 70,
        TripStatus.disposalPending => 88,
        TripStatus.completed => 100,
        TripStatus.cancelled => 0,
      };

      final hasPhoto = status == TripStatus.disposalPending ||
          status == TripStatus.completed;
      final verStatus = status == TripStatus.disposalPending
          ? DisposalVerificationStatus.pending
          : (i == 10
              ? DisposalVerificationStatus.rejected
              : DisposalVerificationStatus.approved);

      return TripModel(
        id: 'trip-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        tripCode: 'TRP-2026-${(1040 - i).toString()}',
        vehicleId: 'veh-${(vehIndex + 1).toString().padLeft(3, '0')}',
        vehicleNumber:
            'TN-19-SV-${(1001 + vehIndex).toString().padLeft(4, '0')}',
        driverId: 'drv-${(drvIndex + 1).toString().padLeft(3, '0')}',
        driverName: _driverNames[drvIndex],
        collectionLocation: _collectionZones[i % _collectionZones.length],
        disposalLocationId: disp.id,
        disposalLocationName: disp.name,
        scheduledAt: scheduled,
        startedAt: started,
        completedAt: completed,
        status: status,
        instructions:
            'Collect residential septage and dispose only at ${disp.name}.',
        progressPercent: progress,
        samplePhotoTitle: hasPhoto
            ? 'Sample Disposal Photo #${1040 - i} (Demo Placeholder)'
            : null,
        photoTimestamp:
            hasPhoto ? scheduled.add(const Duration(hours: 1, minutes: 25)) : null,
        photoLat: hasPhoto ? disp.latitude + 0.0002 : null,
        photoLng: hasPhoto ? disp.longitude - 0.0001 : null,
        verificationStatus: verStatus,
        verificationRemarks: verStatus == DisposalVerificationStatus.approved
            ? 'Verified against sample log.'
            : (verStatus == DisposalVerificationStatus.rejected
                ? 'Photo unclear; re-verification requested.'
                : ''),
      );
    });
  }

  static List<AlertModel> buildAlerts(String panchayatId) {
    final now = DateTime.now();
    return [
      AlertModel(
        id: 'alt-001',
        panchayatId: panchayatId,
        type: AlertType.unauthorisedDisposal,
        severity: AlertSeverity.critical,
        vehicleNumber: 'TN-19-SV-1025',
        tripCode: 'TRP-2026-1037',
        driverName: _driverNames[24],
        message:
            'Sample alert: vehicle stopped outside the assigned disposal-site radius fence.',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      AlertModel(
        id: 'alt-003',
        panchayatId: panchayatId,
        type: AlertType.gpsSignalLoss,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1028',
        tripCode: 'TRP-2026-1035',
        driverName: _driverNames[1],
        message: 'No simulated telemetry update received in last 15 minutes.',
        createdAt: now.subtract(const Duration(hours: 1, minutes: 10)),
      ),
      AlertModel(
        id: 'alt-004',
        panchayatId: panchayatId,
        type: AlertType.missingDisposalPhoto,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1026',
        tripCode: 'TRP-2026-1036',
        driverName: _driverNames[25],
        message: 'Trip marked Disposal Pending without verified clear photo.',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AlertModel(
        id: 'alt-005',
        panchayatId: panchayatId,
        type: AlertType.unusualDeviation,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1024',
        tripCode: 'TRP-2026-1039',
        driverName: _driverNames[23],
        message: 'Route deviated 2.4 km from scheduled FSTP corridor.',
        createdAt: now.subtract(const Duration(hours: 3, minutes: 15)),
      ),
      AlertModel(
        id: 'alt-006',
        panchayatId: panchayatId,
        type: AlertType.tripDelay,
        severity: AlertSeverity.information,
        vehicleNumber: 'TN-19-SV-1029',
        tripCode: 'TRP-2026-1034',
        driverName: _driverNames[2],
        message: 'Arrival at disposal facility delayed by 20 minutes.',
        createdAt: now.subtract(const Duration(hours: 4, minutes: 40)),
      ),
      AlertModel(
        id: 'alt-007',
        panchayatId: panchayatId,
        type: AlertType.maintenanceReminder,
        severity: AlertSeverity.information,
        vehicleNumber: 'TN-19-SV-1032',
        driverName: _driverNames[5],
        message: 'Fitness certificate renewal due within 15 days.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      AlertModel(
        id: 'alt-008',
        panchayatId: panchayatId,
        type: AlertType.maintenanceReminder,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1033',
        driverName: _driverNames[6],
        message: 'Vacuum pump servicing overdue by 500 km.',
        createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        isResolved: true,
        resolutionRemarks: 'Scheduled for service bay on Monday.',
        resolvedAt: now.subtract(const Duration(hours: 12)),
      ),
      AlertModel(
        id: 'alt-009',
        panchayatId: panchayatId,
        type: AlertType.paymentPending,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1024',
        tripCode: 'TRP-2026-1039',
        driverName: _driverNames[23],
        message: 'Sample UPI payment is pending confirmation.',
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
    ];
  }

  static List<PaymentModel> buildPayments(
    String panchayatId,
    List<TripModel> trips,
  ) {
    final completed = trips
        .where((trip) => trip.status == TripStatus.completed)
        .toList();
    return List.generate(completed.length, (index) {
      final trip = completed[index];
      final status = switch (index % 5) {
        0 => PaymentStatus.pending,
        1 => PaymentStatus.failed,
        _ => PaymentStatus.paid,
      };
      return PaymentModel(
        id: 'pay-${(index + 1).toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        tripId: trip.id,
        tripCode: trip.tripCode,
        vehicleNumber: trip.vehicleNumber,
        disposalLocationId: trip.disposalLocationId,
        disposalLocationName: trip.disposalLocationName,
        amount: 1200 + (index % 4) * 250,
        method: PaymentMethod.upi,
        status: status,
        referenceNumber: 'DEMO-UPI-${(4800 + index).toString()}',
        createdAt: trip.completedAt ?? trip.scheduledAt,
      );
    });
  }
}

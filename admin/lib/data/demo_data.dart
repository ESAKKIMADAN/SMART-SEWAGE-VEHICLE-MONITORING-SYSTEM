import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/payment_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Unified demonstration dataset aligned with Driver APK (`TN-19-SV-1042`,
/// `Madan Kumar`, `TRP-CGL-101`, `Chengalpattu FSTP & STP Plant`) and
/// Super Admin overview.
class DemoData {
  DemoData._();

  static const List<String> _ownerNames = [
    'K. Murugan (Chengalpattu Fleet)',
    'Maraimalai Nagar CleanFleet',
    'Sri Lakshmi Septic Tankers',
    'Chengalpattu Enviro Care',
    'Bharath Civic Solutions',
  ];

  static const List<String> _driverNames = [
    'Madan Kumar',
    'Senthil Nathan',
    'Muthu Kumar',
    'Vigneshwaran S',
    'Prakash Raj',
    'Ramesh Babu',
    'Arjun Pandian',
    'Dinesh Vel',
    'Saravanan M',
    'Suresh Kannan',
  ];

  static const List<String> _collectionZones = [
    'Ward 4 Old Bus Stand Septic Tank, Chengalpattu',
    'Singaperumal Koil Public Toilet Block',
    'Chengalpattu Government Hospital Quarter',
    'Service Zone 4 - Kattankulathur Road',
    'Service Zone 5 - Potheri Approach',
    'Service Zone 6 - Guduvancheri Approach',
  ];

  static List<OwnerModel> buildOwners(String panchayatId) {
    return List.generate(_ownerNames.length, (i) {
      if (i == 0) {
        return OwnerModel(
          id: 'own-01',
          panchayatId: panchayatId,
          name: _ownerNames[0],
          mobileNumber: '+91 98400 77889',
          email: 'chengalpattu.fleet@gmail.com',
          address: 'G.S.T. Road, Chengalpattu',
          registrationDetails: 'TN-CGL-REG-2025-101',
          isActive: true,
        );
      }
      final num = i + 1;
      return OwnerModel(
        id: 'own-0$num',
        panchayatId: panchayatId,
        name: _ownerNames[i],
        mobileNumber: '+91 98421 ${10100 + i * 37}',
        email: 'owner$num@chengalpattu.gov.in',
        address: 'Maraimalai Nagar service area, Chengalpattu',
        registrationDetails: 'TN-PANCH-REG-2025-${100 + num}',
        isActive: true,
      );
    });
  }

  static List<DriverModel> buildDrivers(String panchayatId) {
    final now = DateTime.now();
    return List.generate(_driverNames.length, (i) {
      if (i == 0) {
        return DriverModel(
          id: 'drv-01',
          panchayatId: panchayatId,
          name: 'Madan Kumar',
          mobileNumber: '+91 98400 11223',
          email: 'madan.driver@chengalpattu.gov.in',
          licenceNumber: 'TN19-2019004512',
          licenceExpiry: now.add(const Duration(days: 420)),
          loginPin: '1234',
          assignedVehicleId: 'veh-01',
          assignedVehicleNumber: 'TN-19-SV-1042',
          employmentStatus: DriverEmploymentStatus.active,
        );
      }
      final num = i + 1;
      final empStatus = i == 8
          ? DriverEmploymentStatus.onLeave
          : (i == 9
              ? DriverEmploymentStatus.inactive
              : DriverEmploymentStatus.active);
      final hasVehicle = i < 8;
      final reg = 'TN-19-SV-${(1042 + i).toString().padLeft(4, '0')}';

      return DriverModel(
        id: 'drv-${num.toString().padLeft(2, '0')}',
        panchayatId: panchayatId,
        name: _driverNames[i],
        mobileNumber: '+91 97890 ${20100 + i * 41}',
        email: 'driver$num@chengalpattu.gov.in',
        licenceNumber: 'TN19-202000${1200 + i}',
        licenceExpiry: now.add(Duration(days: 90 + i * 25)),
        loginPin: '1234',
        assignedVehicleId:
            hasVehicle ? 'veh-${num.toString().padLeft(2, '0')}' : null,
        assignedVehicleNumber: hasVehicle ? reg : null,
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
    const capacities = [6000, 8000, 3000, 5000];

    return List.generate(12, (i) {
      if (i == 0) {
        return VehicleModel(
          id: 'veh-01',
          panchayatId: panchayatId,
          registrationNumber: 'TN-19-SV-1042',
          vehicleType: 'Vacuum Suction Tanker',
          capacityLitres: 6000,
          ownerId: 'own-01',
          ownerName: 'K. Murugan (Chengalpattu Fleet)',
          ownerPhone: '+91 98400 77889',
          ownerEmail: 'chengalpattu.fleet@gmail.com',
          assignedDriverId: 'drv-01',
          assignedDriverName: 'Madan Kumar',
          insuranceExpiry: now.add(const Duration(days: 95)),
          fitnessExpiry: now.add(const Duration(days: 22)),
          status: VehicleStatus.assigned,
          lastKnownLat: 12.6995,
          lastKnownLng: 79.9685,
          lastLocationUpdate: now.subtract(const Duration(minutes: 2)),
        );
      }

      final num = i + 1;
      final ownerIndex = i % _ownerNames.length;
      final hasDriver = i < 8;
      final VehicleStatus status;
      if (i < 4) {
        status = VehicleStatus.onTrip;
      } else if (i < 8) {
        status = VehicleStatus.assigned;
      } else if (i < 10) {
        status = VehicleStatus.available;
      } else if (i == 10) {
        status = VehicleStatus.maintenance;
      } else {
        status = VehicleStatus.inactive;
      }

      return VehicleModel(
        id: 'veh-${num.toString().padLeft(2, '0')}',
        panchayatId: panchayatId,
        registrationNumber: 'TN-19-SV-${(1042 + i).toString().padLeft(4, '0')}',
        vehicleType: vehicleTypes[i % vehicleTypes.length],
        capacityLitres: capacities[i % capacities.length],
        ownerId: 'own-0${ownerIndex + 1}',
        ownerName: _ownerNames[ownerIndex],
        ownerPhone: '984201${(1000 + ownerIndex).toString()}',
        ownerEmail: 'contact${ownerIndex + 1}@example.test',
        ownerAddress: 'Maraimalai Nagar service area, Chengalpattu',
        driverName: hasDriver ? _driverNames[i] : '',
        driverPhone: hasDriver ? '978902${(1000 + i).toString()}' : '',
        parkingLocation: 'Maraimalai Nagar vehicle yard',
        ownerPhone: '+91 98421 ${10100 + ownerIndex * 37}',
        ownerEmail: 'owner${ownerIndex + 1}@chengalpattu.gov.in',
        assignedDriverId:
            hasDriver ? 'drv-${num.toString().padLeft(2, '0')}' : null,
        assignedDriverName: hasDriver ? _driverNames[i] : null,
        insuranceExpiry: now.add(Duration(days: 40 + (i * 17) % 300)),
        fitnessExpiry: now.add(Duration(days: 20 + (i * 23) % 300)),
        status: status,
        lastKnownLat: i == 22 ? 12.8004 : 12.7900 + (i % 8) * 0.0035,
        lastKnownLng: i == 22 ? 80.0234 : 80.0200 + (i % 7) * 0.0038,
        lastLocationUpdate: now.subtract(Duration(minutes: (i * 3) % 55)),
        passwordResetRequired: true,
        lastKnownLat: 12.6900 + (i % 5) * 0.015,
        lastKnownLng: 79.9760 + (i % 4) * 0.009,
        lastLocationUpdate: now.subtract(Duration(minutes: i * 3)),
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
        id: 'disp-01',
        panchayatId: panchayatId,
        name: 'Chengalpattu FSTP & STP Plant',
        address: 'G.S.T. Road Treatment Zone, Chengalpattu',
        latitude: 12.6819,
        longitude: 79.9888,
        geofenceRadiusMeters: 200,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543211',
        isOperational: true,
        instructions:
            'Sample site only. Confirm authorisation and operator requirements before use.',
        loginId: 'FSTP-MMN-002',
        passwordResetRequired: true,
        contactPerson: 'S. Arumugam',
        contactNumber: '+91 94431 11220',
        isOperational: true,
        instructions: 'Enter through Gate 2 and scan vehicle inside plant geofence.',
      ),
      DisposalLocationModel(
        id: 'disp-02',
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
        name: 'Maraimalai Nagar STP Station',
        address: 'Industrial Estate Service Road, Maraimalai Nagar',
        latitude: 12.7745,
        longitude: 80.0180,
        geofenceRadiusMeters: 150,
        contactPerson: 'K. Muthu',
        contactNumber: '+91 94432 88990',
        isOperational: true,
        instructions: 'Wait for plant operator sign-off before opening discharge valve.',
      ),
      DisposalLocationModel(
        id: 'disp-03',
        panchayatId: panchayatId,
        name: 'Potheri Transfer & Treatment Facility',
        address: 'Potheri Service Road, Chengalpattu',
        latitude: 12.8210,
        longitude: 80.0390,
        geofenceRadiusMeters: 150,
        contactPerson: 'Test Security Contact',
        contactNumber: '9876543214',
        isOperational: false,
        instructions:
            'Sample site marked inactive. Confirm status with the local authority.',
        loginId: 'FSTP-MMN-005',
        passwordResetRequired: true,
        contactPerson: 'R. Kannan',
        contactNumber: '+91 94433 77881',
        isOperational: true,
        instructions: 'Operate during daytime shift 06:00–19:00.',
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
      TripModel(
        id: 'trip-01',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-101',
        vehicleId: 'veh-01',
        vehicleNumber: 'TN-19-SV-1042',
        driverId: 'drv-01',
        driverName: 'Madan Kumar',
        collectionLocation: _collectionZones[0],
        collectionLat: 12.6921,
        collectionLng: 79.9760,
        disposalLocationId: 'disp-01',
        disposalLocationName: 'Chengalpattu FSTP & STP Plant',
        scheduledAt: now.add(const Duration(minutes: 15)),
        status: TripStatus.assigned,
        instructions:
            'Empty septic tank (~5,000 L) and take directly to Chengalpattu plant.',
      ),
      AlertModel(
        id: 'alt-003',
      TripModel(
        id: 'trip-02',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-102',
        vehicleId: 'veh-01',
        vehicleNumber: 'TN-19-SV-1042',
        driverId: 'drv-01',
        driverName: 'Madan Kumar',
        collectionLocation: _collectionZones[1],
        collectionLat: 12.7615,
        collectionLng: 80.0028,
        disposalLocationId: 'disp-02',
        disposalLocationName: 'Maraimalai Nagar STP Station',
        scheduledAt: now.add(const Duration(hours: 4)),
        status: TripStatus.assigned,
        instructions: 'Afternoon shift clearance. Meet ward supervisor at gate.',
      ),
      TripModel(
        id: 'trip-00',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-098',
        vehicleId: 'veh-01',
        vehicleNumber: 'TN-19-SV-1042',
        driverId: 'drv-01',
        driverName: 'Madan Kumar',
        collectionLocation: _collectionZones[2],
        collectionLat: 12.6875,
        collectionLng: 79.9812,
        startLat: 12.6995,
        startLng: 79.9685,
        disposalLocationId: 'disp-01',
        disposalLocationName: 'Chengalpattu FSTP & STP Plant',
        scheduledAt: now.subtract(const Duration(days: 1, hours: 2)),
        startedAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 50)),
        completedAt: now.subtract(const Duration(days: 1, hours: 1)),
        status: TripStatus.completed,
        instructions: 'Completed yesterday morning.',
        progressPercent: 100,
        samplePhotoTitle: 'LIVE-SCANNER-TN-19-SV-1042',
        disposalPhotoUrl: 'live-scanner://TN-19-SV-1042/1796000000000',
        photoTimestamp: now.subtract(const Duration(days: 1, hours: 1, minutes: 5)),
        photoLat: 12.6819,
        photoLng: 79.9888,
        mlVerified: true,
        mlLabels: 'Sewage Tanker Vehicle (91%), Heavy Truck',
        mlConfidence: 0.91,
        verificationStatus: DisposalVerificationStatus.approved,
        verificationRemarks:
            'Verified: Tanker & Plate TN-19-SV-1042 matched inside Chengalpattu FSTP geofence.',
      ),
      TripModel(
        id: 'trip-03',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-103',
        vehicleId: 'veh-02',
        vehicleNumber: 'TN-19-SV-1043',
        driverId: 'drv-02',
        driverName: 'Senthil Nathan',
        collectionLocation: _collectionZones[3],
        collectionLat: 12.8012,
        collectionLng: 80.0290,
        disposalLocationId: 'disp-02',
        disposalLocationName: 'Maraimalai Nagar STP Station',
        scheduledAt: now.subtract(const Duration(minutes: 45)),
        startedAt: now.subtract(const Duration(minutes: 35)),
        status: TripStatus.inTransit,
        instructions: 'Transporting septage to Maraimalai Nagar STP.',
        progressPercent: 65,
      ),
      TripModel(
        id: 'trip-04',
        panchayatId: panchayatId,
        tripCode: 'TRP-CGL-104',
        vehicleId: 'veh-03',
        vehicleNumber: 'TN-19-SV-1044',
        driverId: 'drv-03',
        driverName: 'Muthu Kumar',
        collectionLocation: _collectionZones[4],
        collectionLat: 12.8235,
        collectionLng: 80.0410,
        disposalLocationId: 'disp-03',
        disposalLocationName: 'Potheri Transfer & Treatment Facility',
        scheduledAt: now.subtract(const Duration(hours: 2)),
        startedAt: now.subtract(const Duration(hours: 1, minutes: 45)),
        status: TripStatus.disposalPending,
        instructions: 'Pending Admin verification review.',
        progressPercent: 85,
        samplePhotoTitle: 'LIVE-SCANNER-TN-19-SV-1044',
        disposalPhotoUrl: 'live-scanner://TN-19-SV-1044/1796001000000',
        photoTimestamp: now.subtract(const Duration(minutes: 20)),
        photoLat: 12.8211,
        photoLng: 80.0391,
        mlVerified: true,
        mlLabels: 'Vacuum Suction Tanker (88%), Truck',
        mlConfidence: 0.88,
        verificationStatus: DisposalVerificationStatus.pending,
      ),
    ];
  }

  static List<AlertModel> buildAlerts(String panchayatId) {
    final now = DateTime.now();
    return [
      AlertModel(
        id: 'alt-001',
        panchayatId: panchayatId,
        type: AlertType.unexpectedStoppage,
        severity: AlertSeverity.critical,
        vehicleNumber: 'TN-19-SV-1043',
        tripCode: 'TRP-CGL-103',
        driverName: 'Senthil Nathan',
        message: 'Stationary for 5 minutes during In Transit phase near Kattankulathur.',
        latitude: 12.8012,
        longitude: 80.0290,
        createdAt: now.subtract(const Duration(minutes: 14)),
      ),
      AlertModel(
        id: 'alt-002',
        panchayatId: panchayatId,
        type: AlertType.maintenanceReminder,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-19-SV-1042',
        driverName: 'Madan Kumar',
        message: 'Fitness certificate renewal due within 22 days.',
        createdAt: now.subtract(const Duration(hours: 3)),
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

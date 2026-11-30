import '../models/alert_model.dart';
import '../models/disposal_location_model.dart';
import '../models/driver_model.dart';
import '../models/owner_model.dart';
import '../models/trip_model.dart';
import '../models/vehicle_model.dart';

/// Realistic local demonstration dataset for initial UI development.
/// Includes 40 vehicles, 10 owners, 32 drivers, 5 authorised disposal points,
/// 24 trips, and 12 alerts.
class DemoData {
  DemoData._();

  static const List<String> _ownerNames = [
    'Murugan Sanitation Services',
    'Kovilpatti CleanFleet Pvt Ltd',
    'Sri Lakshmi Septic Tankers',
    'Thamirabarani Enviro Care',
    'Nellai Vacuum Tankers',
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

  static const List<String> _collectionWards = [
    'Ward 1 - Gandhi Nagar',
    'Ward 2 - Main Bazaar Road',
    'Ward 3 - Bus Stand East',
    'Ward 4 - Anna Colony',
    'Ward 5 - Railway Feeder Rd',
    'Ward 6 - Kamarajar Salai',
    'Ward 7 - Ettayapuram Road',
    'Ward 8 - Pasuvanthanai Cross',
    'Ward 9 - Government Hospital Zone',
    'Ward 10 - Industrial Estate',
    'Ward 11 - Lakshmi Mill Colony',
    'Ward 12 - Shenbagavalli Nagar',
  ];

  static List<OwnerModel> buildOwners(String panchayatId) {
    return List.generate(_ownerNames.length, (i) {
      final num = i + 1;
      return OwnerModel(
        id: 'own-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        name: _ownerNames[i],
        mobileNumber: '+91 98421 ${10100 + i * 37}',
        email: 'contact${num}@sanitationfleet.example',
        address: '${12 + i * 3}, Bypass Service Road, Kovilpatti - 628501',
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
          ? 'TN-69-SV-${(1001 + i).toString().padLeft(4, '0')}'
          : null;

      return DriverModel(
        id: 'drv-${num.toString().padLeft(3, '0')}',
        panchayatId: panchayatId,
        name: _driverNames[i],
        mobileNumber: '+91 97890 ${20100 + i * 41}',
        email: 'driver$num@kovilpattipanchayat.example',
        licenceNumber: 'TN69 201900${1200 + i}',
        licenceExpiry: now.add(Duration(days: 60 + i * 25)),
        assignedVehicleId:
            hasVehicle ? 'veh-${num.toString().padLeft(3, '0')}' : null,
        assignedVehicleNumber: vehicleNumber,
        employmentStatus: empStatus,
      );
    });
  }

  static List<VehicleModel> buildVehicles(String panchayatId) {
    final now = DateTime(2026, 11, 30, 22, 45);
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
        registrationNumber: 'TN-69-SV-${(1001 + i).toString().padLeft(4, '0')}',
        vehicleType: vehicleTypes[i % vehicleTypes.length],
        capacityLitres: capacities[i % capacities.length],
        ownerId: 'own-${(ownerIndex + 1).toString().padLeft(3, '0')}',
        ownerName: _ownerNames[ownerIndex],
        assignedDriverId:
            hasDriver ? 'drv-${num.toString().padLeft(3, '0')}' : null,
        assignedDriverName: hasDriver ? _driverNames[i] : null,
        insuranceExpiry: now.add(Duration(days: 30 + (i * 17) % 365)),
        fitnessExpiry: now.add(Duration(days: 15 + (i * 23) % 365)),
        status: status,
        lastKnownLat: 9.1700 + (i % 8) * 0.0045,
        lastKnownLng: 77.8600 + (i % 7) * 0.0052,
        lastLocationUpdate: now.subtract(Duration(minutes: (i * 3) % 45)),
      );
    });
  }

  static List<DisposalLocationModel> buildDisposalLocations(
      String panchayatId) {
    return [
      DisposalLocationModel(
        id: 'disp-001',
        panchayatId: panchayatId,
        name: 'Kovilpatti FSTP - North Zone',
        address: 'Survey No. 412, Ettayapuram Bypass, Kovilpatti - 628501',
        latitude: 9.1842,
        longitude: 77.8765,
        geofenceRadiusMeters: 150,
        contactPerson: 'Er. Palanisamy R',
        contactNumber: '+91 94431 55001',
        isOperational: true,
        instructions:
            'Weigh-in at gate, connect discharge hose to Bay 1 or Bay 2, upload timestamped disposal photo.',
      ),
      DisposalLocationModel(
        id: 'disp-002',
        panchayatId: panchayatId,
        name: 'Sattur Road Sewage Treatment Plant',
        address: 'NH-44 Service Lane, North Kovilpatti - 628502',
        latitude: 9.1965,
        longitude: 77.8689,
        geofenceRadiusMeters: 200,
        contactPerson: 'Smt. Kavitha Devi',
        contactNumber: '+91 94431 55002',
        isOperational: true,
        instructions:
            'Mandatory operator sign-off required for tankers above 5,000L capacity.',
      ),
      DisposalLocationModel(
        id: 'disp-003',
        panchayatId: panchayatId,
        name: 'Pasuvanthanai Decanting Station',
        address: 'Municipal Compost Yard Rd, East Ward - 628501',
        latitude: 9.1648,
        longitude: 77.8912,
        geofenceRadiusMeters: 120,
        contactPerson: 'Sri. Balasubramanian',
        contactNumber: '+91 94431 55003',
        isOperational: true,
        instructions:
            'Open 06:00 AM to 08:00 PM. Confirm valve closure before exit.',
      ),
      DisposalLocationModel(
        id: 'disp-004',
        panchayatId: panchayatId,
        name: 'Industrial Estate Effluent Bay',
        address: 'SIDCO Phase II, Kovilpatti - 628503',
        latitude: 9.1580,
        longitude: 77.8540,
        geofenceRadiusMeters: 175,
        contactPerson: 'Er. Ramesh Krishnan',
        contactNumber: '+91 94431 55004',
        isOperational: true,
        instructions: 'Authorized for commercial and institutional septage.',
      ),
      DisposalLocationModel(
        id: 'disp-005',
        panchayatId: panchayatId,
        name: 'South Lagoon Stabilization Pond',
        address: 'Old Kalugumalai Road, Kovilpatti - 628501',
        latitude: 9.1492,
        longitude: 77.8615,
        geofenceRadiusMeters: 150,
        contactPerson: 'Sri. Veerapandian',
        contactNumber: '+91 94431 55005',
        isOperational: false,
        instructions:
            'Temporarily closed for desilting maintenance until next month.',
      ),
    ];
  }

  static List<TripModel> buildTrips(String panchayatId) {
    final base = DateTime(2026, 11, 30, 8, 0);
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
      final scheduled = base.subtract(Duration(hours: i * 3));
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
            'TN-69-SV-${(1001 + vehIndex).toString().padLeft(4, '0')}',
        driverId: 'drv-${(drvIndex + 1).toString().padLeft(3, '0')}',
        driverName: _driverNames[drvIndex],
        collectionLocation: _collectionWards[i % _collectionWards.length],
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
    final now = DateTime(2026, 11, 30, 22, 30);
    return [
      AlertModel(
        id: 'alt-001',
        panchayatId: panchayatId,
        type: AlertType.unauthorisedDisposal,
        severity: AlertSeverity.critical,
        vehicleNumber: 'TN-69-SV-1025',
        tripCode: 'TRP-2026-1037',
        driverName: _driverNames[24],
        message:
            'Vehicle stopped outside authorised disposal geofence near Canal Road.',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      AlertModel(
        id: 'alt-002',
        panchayatId: panchayatId,
        type: AlertType.unexpectedStoppage,
        severity: AlertSeverity.critical,
        vehicleNumber: 'TN-69-SV-1023',
        tripCode: 'TRP-2026-1040',
        driverName: _driverNames[22],
        message: 'Stationary for 24 minutes during In Transit phase.',
        createdAt: now.subtract(const Duration(minutes: 34)),
      ),
      AlertModel(
        id: 'alt-003',
        panchayatId: panchayatId,
        type: AlertType.gpsSignalLoss,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-69-SV-1028',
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
        vehicleNumber: 'TN-69-SV-1026',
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
        vehicleNumber: 'TN-69-SV-1024',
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
        vehicleNumber: 'TN-69-SV-1029',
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
        vehicleNumber: 'TN-69-SV-1032',
        driverName: _driverNames[5],
        message: 'Fitness certificate renewal due within 15 days.',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      AlertModel(
        id: 'alt-008',
        panchayatId: panchayatId,
        type: AlertType.maintenanceReminder,
        severity: AlertSeverity.warning,
        vehicleNumber: 'TN-69-SV-1033',
        driverName: _driverNames[6],
        message: 'Vacuum pump servicing overdue by 500 km.',
        createdAt: now.subtract(const Duration(days: 1, hours: 5)),
        isResolved: true,
        resolutionRemarks: 'Scheduled for service bay on Monday.',
        resolvedAt: now.subtract(const Duration(hours: 12)),
      ),
    ];
  }
}

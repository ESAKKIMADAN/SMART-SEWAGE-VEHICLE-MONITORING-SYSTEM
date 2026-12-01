import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 4: Account details showing Vehicle, Owner (phone & gmail), and Current Driver.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final vehicle = store.vehicle;
    final driver = store.driver;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SectionCard(
          title: s.vehicleDetails,
          trailing: vehicle == null
              ? null
              : StatusChip(
                  label: s.vehicleStatusLabel(vehicle.status),
                  color: Colors.teal,
                ),
          child: vehicle == null
              ? const Text('-')
              : Column(
                  children: [
                    KeyValueRow(
                      label: s.vehicleNumber,
                      value: vehicle.registrationNumber,
                    ),
                    KeyValueRow(
                      label: s.vehicleType,
                      value: vehicle.vehicleType,
                    ),
                    KeyValueRow(
                      label: s.capacity,
                      value: '${vehicle.capacityLitres} L',
                    ),
                    KeyValueRow(
                      label: s.t('Insurance Exp.', 'காப்பீடு தேதி'),
                      value: formatDateTime(vehicle.insuranceExpiry)
                          .split(' ')
                          .first,
                    ),
                    KeyValueRow(
                      label: s.t('Fitness Exp.', 'தகுதிச் சான்று'),
                      value: formatDateTime(vehicle.fitnessExpiry)
                          .split(' ')
                          .first,
                    ),
                  ],
                ),
        ),
        SectionCard(
          title: s.ownerDetails,
          child: vehicle == null
              ? const Text('-')
              : Column(
                  children: [
                    KeyValueRow(
                      label: s.ownerName,
                      value: vehicle.ownerName,
                    ),
                    KeyValueRow(
                      label: s.ownerPhone,
                      value: vehicle.ownerPhone.isEmpty
                          ? '-'
                          : vehicle.ownerPhone,
                    ),
                    KeyValueRow(
                      label: s.ownerGmail,
                      value: vehicle.ownerEmail.isEmpty
                          ? '-'
                          : vehicle.ownerEmail,
                    ),
                  ],
                ),
        ),
        SectionCard(
          title: s.driverDetails,
          child: driver == null
              ? const Text('-')
              : Column(
                  children: [
                    KeyValueRow(label: s.driverName, value: driver.name),
                    KeyValueRow(
                      label: s.driverPhone,
                      value: driver.mobileNumber,
                    ),
                    KeyValueRow(label: s.driverGmail, value: driver.email),
                    KeyValueRow(
                      label: s.licenceNo,
                      value: driver.licenceNumber,
                    ),
                  ],
                ),
        ),
        SizedBox(
          height: 46,
          child: OutlinedButton.icon(
            onPressed: store.signOut,
            icon: const Icon(Icons.logout),
            label: Text(s.logout),
          ),
        ),
      ],
    );
  }
}

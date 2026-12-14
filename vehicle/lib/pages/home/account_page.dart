import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Page 4: Clean Account screen with soft light-green Vehicle card and black text.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.store});

  final DriverStore store;

  Future<void> _callPhone(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    await launchUrl(Uri.parse('tel:$cleaned'));
  }

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final vehicle = store.vehicle;
    final driver = store.driver;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Very Light Green Vehicle Summary Card with crisp black text
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: DriverApp.lightGreenCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: DriverApp.lightGreenBorder),
          ),
          child: vehicle == null
              ? Text(
                  s.vehicleDetails,
                  style: const TextStyle(color: DriverApp.blackText),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.vehicleDetails,
                                style: const TextStyle(
                                  color: DriverApp.subtleLabel,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                vehicle.registrationNumber,
                                style: const TextStyle(
                                  color: DriverApp.blackText,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: DriverApp.lightGreenBorder),
                          ),
                          child: Text(
                            s.vehicleStatusLabel(vehicle.status),
                            style: const TextStyle(
                              color: DriverApp.blackText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.vehicleType,
                                style: const TextStyle(
                                  color: DriverApp.subtleLabel,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                vehicle.vehicleType,
                                style: const TextStyle(
                                  color: DriverApp.blackText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.capacity,
                                style: const TextStyle(
                                  color: DriverApp.subtleLabel,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                '${vehicle.capacityLitres} L',
                                style: const TextStyle(
                                  color: DriverApp.blackText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),

        // Owner Card (with quick call action button)
        SectionCard(
          title: s.ownerDetails,
          trailing: (vehicle != null && vehicle.ownerPhone.isNotEmpty)
              ? CircleAvatar(
                  radius: 18,
                  backgroundColor: DriverApp.logoGreen,
                  child: IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    onPressed: () => _callPhone(vehicle.ownerPhone),
                    icon: const Icon(Icons.phone, color: Colors.white),
                  ),
                )
              : null,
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

        // Current Driver Card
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
          height: 48,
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

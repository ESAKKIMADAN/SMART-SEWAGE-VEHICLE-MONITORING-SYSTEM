import 'package:flutter/material.dart';

import '../../services/driver_store.dart';
import '../../widgets/common_widgets.dart';

/// Step 9: Past trips (date, FSTP, amount, status) and Driver/Vehicle account.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.store});

  final DriverStore store;

  @override
  Widget build(BuildContext context) {
    final driver = store.driver;
    final vehicle = store.vehicle;
    final history = store.pastTrips;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: 'Trip History',
          child: history.isEmpty
              ? const Text('No completed trips yet.')
              : Column(
                  children: history.map((t) {
                    final date = t.completedAt ?? t.scheduledAt;
                    final dateStr =
                        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${t.disposalLocationName} • Rs. ${t.amount.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('$dateStr • ${t.tripCode}'),
                      trailing: StatusChip(
                        label: t.status.label,
                        color: const Color(0xFF0B6E31),
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: 'Account',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Driver: ${driver?.name ?? '-'}'),
              Text('Vehicle: ${vehicle?.registrationNumber ?? '-'}'),
              Text('Backend: ${store.repository.backendLabel}'),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: store.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

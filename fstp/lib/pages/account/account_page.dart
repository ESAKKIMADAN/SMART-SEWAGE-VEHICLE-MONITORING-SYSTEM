import 'package:flutter/material.dart';

import '../../core/fstp_config.dart';
import '../../core/utils/formatters.dart';
import '../../services/fstp_store.dart';
import '../../services/local_fstp_repository.dart';
import '../../widgets/fstp_widgets.dart';
import '../demo/demo_console_page.dart';

/// Tab "Account": who is signed in, which FSTP, the Admin amount, sign out.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.store});

  final FstpStore store;

  Future<void> _signOut(BuildContext context) async {
    final open = store.openVisits.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(open > 0
            ? '$open vehicle(s) are still open at the gate. They stay saved '
                'and can be continued after you sign in again.'
            : 'You will need your FSTP Login ID and password to sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true) await store.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final site = store.site!;
    final session = store.session!;
    final repo = store.repository;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: 'Security user',
          child: Column(
            children: [
              KeyValueRow(label: 'Name', value: session.displayName, bold: true),
              KeyValueRow(label: 'Login ID', value: session.loginId),
              KeyValueRow(label: 'Phone', value: site.securityPhone),
            ],
          ),
        ),
        SectionCard(
          title: 'This FSTP',
          child: Column(
            children: [
              KeyValueRow(label: 'Name', value: site.name, bold: true),
              KeyValueRow(label: 'Address', value: site.address),
              KeyValueRow(label: 'FSTP ID', value: site.id),
              KeyValueRow(label: 'Panchayat', value: site.panchayatId),
              KeyValueRow(
                label: 'Status',
                value: site.isOperational ? 'Operational' : 'Not operational',
              ),
              KeyValueRow(
                label: 'Admin amount',
                value: site.tariffPaise == null
                    ? 'Not set'
                    : Fmt.rupees(site.tariffPaise!),
                bold: true,
              ),
              KeyValueRow(
                label: 'Amount updated',
                value: Fmt.dateTime(site.tariffUpdatedAt),
              ),
            ],
          ),
        ),
        SectionCard(
          title: 'App',
          child: Column(
            children: [
              KeyValueRow(label: 'Name', value: FstpConfig.appName),
              KeyValueRow(
                label: 'Data',
                value: store.isDemo ? 'DEMO (local test data)' : 'Live server',
              ),
              KeyValueRow(
                label: 'Payments',
                value: store.testMode ? 'TEST (no real money)' : 'Live',
              ),
              KeyValueRow(
                label: 'Waiting to sync',
                value: '${store.pendingSyncCount}',
              ),
            ],
          ),
        ),
        if (store.isDemo && repo is LocalFstpRepository)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => DemoConsolePage(store: store, repo: repo),
              )),
              icon: const Icon(Icons.science_outlined),
              label: const Text('Demo console (simulate Admin & Driver)'),
            ),
          ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111827)),
          onPressed: () => _signOut(context),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

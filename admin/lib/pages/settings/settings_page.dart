import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/panchayat_admin_store.dart';

/// Settings page for Panchayat info, admin profile, notification preferences, and logout.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.store,
    required this.onLogout,
  });

  final PanchayatAdminStore store;
  final VoidCallback onLogout;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _panchayatNameCtrl;
  late TextEditingController _panchayatCodeCtrl;
  late TextEditingController _districtCtrl;
  late TextEditingController _adminNameCtrl;
  late TextEditingController _adminEmailCtrl;
  late TextEditingController _adminPhoneCtrl;

  late bool _notifyCritical;
  late bool _notifyDisposal;
  late bool _notifyMaintenance;
  late bool _notifyDigest;

  @override
  void initState() {
    super.initState();
    final s = widget.store;
    _panchayatNameCtrl = TextEditingController(text: s.panchayatName);
    _panchayatCodeCtrl = TextEditingController(text: s.panchayatCode);
    _districtCtrl = TextEditingController(text: s.district);
    _adminNameCtrl = TextEditingController(text: s.adminName);
    _adminEmailCtrl = TextEditingController(text: s.adminEmail);
    _adminPhoneCtrl = TextEditingController(text: s.adminPhone);
    _notifyCritical = s.notifyCriticalAlerts;
    _notifyDisposal = s.notifyDisposalPending;
    _notifyMaintenance = s.notifyMaintenanceReminders;
    _notifyDigest = s.notifyDailyDigest;
  }

  @override
  void dispose() {
    _panchayatNameCtrl.dispose();
    _panchayatCodeCtrl.dispose();
    _districtCtrl.dispose();
    _adminNameCtrl.dispose();
    _adminEmailCtrl.dispose();
    _adminPhoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionCard(
            title: 'Panchayat Information',
            child: Column(
              children: [
                TextFormField(
                  controller: _panchayatNameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Panchayat Name *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _panchayatCodeCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Panchayat Code *'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _districtCtrl,
                        decoration: const InputDecoration(
                            labelText: 'District & State *'),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Administrator Profile & Contact Details',
            child: Column(
              children: [
                TextFormField(
                  controller: _adminNameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Administrator Name *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _adminEmailCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Official Email *'),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Valid email required'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _adminPhoneCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Contact Number *'),
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Valid phone required'
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Notification Preferences',
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Critical Fleet & Unauthorised Disposal Alerts'),
                  value: _notifyCritical,
                  onChanged: (v) => setState(() => _notifyCritical = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pending Disposal Photo Verification'),
                  value: _notifyDisposal,
                  onChanged: (v) => setState(() => _notifyDisposal = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Insurance & Fitness Certificate Reminders'),
                  value: _notifyMaintenance,
                  onChanged: (v) => setState(() => _notifyMaintenance = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Daily Panchayat Operations Summary'),
                  value: _notifyDigest,
                  onChanged: (v) => setState(() => _notifyDigest = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Account Settings',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Password management and session authentication will be enabled once Supabase Auth is connected.',
                    style: TextStyle(
                        fontSize: 13, color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  onPressed: widget.onLogout,
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                widget.store.updateSettings(
                  panchayatName: _panchayatNameCtrl.text.trim(),
                  panchayatCode: _panchayatCodeCtrl.text.trim(),
                  district: _districtCtrl.text.trim(),
                  adminName: _adminNameCtrl.text.trim(),
                  adminEmail: _adminEmailCtrl.text.trim(),
                  adminPhone: _adminPhoneCtrl.text.trim(),
                  notifyCriticalAlerts: _notifyCritical,
                  notifyDisposalPending: _notifyDisposal,
                  notifyMaintenanceReminders: _notifyMaintenance,
                  notifyDailyDigest: _notifyDigest,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Panchayat settings saved (demo mode).')),
                );
              },
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }
}

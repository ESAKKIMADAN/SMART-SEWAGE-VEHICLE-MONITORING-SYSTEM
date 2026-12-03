import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/store.dart';
import '../../widgets/common.dart';

class PanchayatsPage extends StatefulWidget {
  const PanchayatsPage({super.key, required this.store});
  final SuperAdminStore store;

  @override
  State<PanchayatsPage> createState() => _PanchayatsPageState();
}

class _PanchayatsPageState extends State<PanchayatsPage> {
  String _query = '';

  Future<void> _edit(Panchayat? existing) async {
    final existingAccount =
        existing == null ? null : widget.store.adminAccountFor(existing.id);
    final result = await showDialog<_PanchayatFormResult>(
      context: context,
      builder: (_) => _PanchayatDialog(
        existing: existing,
        existingAccount: existingAccount,
        takenIds: widget.store.panchayats.map((p) => p.id).toSet(),
      ),
    );
    if (result == null || !mounted) return;
    final err = existing == null
        ? await widget.store.createPanchayat(result.panchayat)
        : await widget.store.updatePanchayat(result.panchayat);
    if (err != null) {
      if (mounted) showSnack(context, err, error: true);
      return;
    }

    String msg = existing == null ? 'Panchayat added.' : 'Panchayat updated.';
    if (result.adminLoginId.isNotEmpty) {
      final adminErr = await widget.store.provisionPanchayatAdmin(
        panchayatId: result.panchayat.id,
        loginId: result.adminLoginId,
        email: result.adminEmail.isNotEmpty
            ? result.adminEmail
            : '${result.adminLoginId.toLowerCase()}@ssvms.gov.in',
        password: result.adminPassword,
        fullName: result.panchayat.contactName,
      );
      if (adminErr != null) {
        if (mounted) showSnack(context, adminErr, error: true);
        return;
      }
      msg = 'Saved ${result.panchayat.name} with Admin ID ${result.adminLoginId}.';
    }
    if (!mounted) return;
    showSnack(context, msg);
  }

  Future<void> _provisionAdmin(Panchayat p) async {
    final existingAccount = widget.store.adminAccountFor(p.id);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ProvisionAdminDialog(
        store: widget.store,
        panchayat: p,
        existingAccount: existingAccount,
      ),
    );
    if (saved == true && mounted) {
      showSnack(context, 'Panchayat Admin login saved for ${p.name}.');
    }
  }

  Future<void> _toggle(Panchayat p) async {
    final suspend = p.status == PanchayatStatus.active;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(suspend ? 'Suspend ${p.name}?' : 'Activate ${p.name}?'),
        content: Text(suspend
            ? 'The Panchayat is marked as suspended and its Admin cannot sign in. Data is kept.'
            : 'The Panchayat and its Admin login are active again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(suspend ? 'Suspend' : 'Activate')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final err = await widget.store.updatePanchayat(
      p.copyWith(status: suspend ? PanchayatStatus.suspended : PanchayatStatus.active),
    );
    if (!mounted) return;
    showSnack(context, err ?? 'Status updated.', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final q = _query.toLowerCase();
    final list = store.panchayats
        .where((p) =>
            q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.district.toLowerCase().contains(q) ||
            p.adminLoginId.toLowerCase().contains(q))
        .toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(
        title: 'Panchayat & Admin Accounts',
        subtitle: '${store.panchayats.length} registered · Only 1 Super Admin allowed',
        actions: [
          SearchField(hint: 'Search name, district or Admin ID', onChanged: (v) => setState(() => _query = v)),
          FilledButton.icon(
            onPressed: () => _edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Add Panchayat & Admin'),
          ),
        ],
      ),
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.lightGreenCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.lightGreenBorder),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_user_outlined, size: 18, color: AppTheme.logoGreen),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Single Super Admin Policy: Only ONE Super Admin exists. Create or reset Panchayat Admin Login IDs and passwords here.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.blackText, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
      DataCard(
        columns: const ['Panchayat', 'Admin Login ID', 'District', 'Contact', 'Vehicles', 'Status', 'Actions'],
        rows: [
          for (final p in list)
            DataRow(cells: [
              DataCell(Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(
                Builder(builder: (_) {
                  final acct = store.adminAccountFor(p.id);
                  final idLabel = (acct?.loginId.isNotEmpty ?? false)
                      ? acct!.loginId
                      : p.adminLoginId;
                  return idLabel.isNotEmpty
                      ? StatusBadge(idLabel, Tone.green)
                      : const Text('Not assigned', style: TextStyle(color: AppTheme.subtleLabel));
                }),
              ),
              DataCell(Text(p.district)),
              DataCell(Text([p.contactName, p.contactPhone].where((s) => s.isNotEmpty).join(' · ').isEmpty
                  ? '—'
                  : [p.contactName, p.contactPhone].where((s) => s.isNotEmpty).join(' · '))),
              DataCell(Text('${store.vehicles.where((v) => v.panchayatId == p.id).length}')),
              DataCell(StatusBadge(p.status.label, p.status == PanchayatStatus.active ? Tone.green : Tone.red)),
              DataCell(Row(children: [
                IconButton(
                  tooltip: 'Create / Update Admin ID & Password',
                  icon: const Icon(Icons.vpn_key_outlined, color: AppTheme.logoGreen),
                  onPressed: () => _provisionAdmin(p),
                ),
                IconButton(tooltip: 'Edit Panchayat', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(p)),
                IconButton(
                  tooltip: p.status == PanchayatStatus.active ? 'Suspend' : 'Activate',
                  icon: Icon(p.status == PanchayatStatus.active ? Icons.block : Icons.check_circle_outline),
                  onPressed: () => _toggle(p),
                ),
              ])),
            ]),
        ],
      ),
    ]);
  }
}

class _PanchayatFormResult {
  const _PanchayatFormResult({
    required this.panchayat,
    required this.adminLoginId,
    required this.adminEmail,
    required this.adminPassword,
  });

  final Panchayat panchayat;
  final String adminLoginId;
  final String adminEmail;
  final String adminPassword;
}

class _PanchayatDialog extends StatefulWidget {
  const _PanchayatDialog({
    required this.existing,
    required this.existingAccount,
    required this.takenIds,
  });
  final Panchayat? existing;
  final PanchayatAdminAccount? existingAccount;
  final Set<String> takenIds;

  @override
  State<_PanchayatDialog> createState() => _PanchayatDialogState();
}

class _PanchayatDialogState extends State<_PanchayatDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _district = TextEditingController(text: widget.existing?.district ?? 'Chengalpattu');
  late final _contact = TextEditingController(text: widget.existing?.contactName);
  late final _phone = TextEditingController(text: widget.existing?.contactPhone);
  late final _email = TextEditingController(
    text: widget.existingAccount?.email ?? widget.existing?.contactEmail ?? '',
  );
  late final _adminLoginId = TextEditingController(
    text: widget.existingAccount?.loginId ?? widget.existing?.adminLoginId ?? '',
  );
  final _adminPassword = TextEditingController();
  bool _hidePass = true;

  @override
  void dispose() {
    for (final c in [_name, _district, _contact, _phone, _email, _adminLoginId, _adminPassword]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  String _newId(String name) {
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    var id = 'panchayat-$slug';
    var n = 2;
    while (widget.takenIds.contains(id)) {
      id = 'panchayat-$slug-$n';
      n++;
    }
    return id;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final old = widget.existing;
    final loginId = _adminLoginId.text.trim().toUpperCase();
    final email = _email.text.trim();
    final result = old == null
        ? Panchayat(
            id: _newId(_name.text.trim()),
            name: _name.text.trim(),
            district: _district.text.trim(),
            contactName: _contact.text.trim(),
            contactPhone: _phone.text.trim(),
            contactEmail: email,
            adminLoginId: loginId,
          )
        : old.copyWith(
            name: _name.text.trim(),
            district: _district.text.trim(),
            contactName: _contact.text.trim(),
            contactPhone: _phone.text.trim(),
            contactEmail: email,
            adminLoginId: loginId.isNotEmpty ? loginId : old.adminLoginId,
          );
    Navigator.pop(
      context,
      _PanchayatFormResult(
        panchayat: result,
        adminLoginId: loginId,
        adminEmail: email,
        adminPassword: _adminPassword.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.existing == null ? 'Add Panchayat & Admin' : 'Edit Panchayat'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextFormField(
                    controller: _name, decoration: const InputDecoration(labelText: 'Panchayat name *'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _district, decoration: const InputDecoration(labelText: 'District *'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(controller: _contact, decoration: const InputDecoration(labelText: 'Admin / officer full name')),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Contact phone')),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Admin / contact email')),
                const SizedBox(height: 18),
                const Text(
                  'Panchayat Admin Login (Created by Super Admin)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.blackText),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _adminLoginId,
                  decoration: const InputDecoration(
                    labelText: 'Admin Login ID (e.g. MDR-ADMIN-03)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _adminPassword,
                  obscureText: _hidePass,
                  validator: (v) {
                    if (_adminLoginId.text.trim().isNotEmpty &&
                        widget.existingAccount == null &&
                        (v == null || v.trim().length < 6)) {
                      return 'Enter at least 6 characters when assigning a new Admin ID';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: widget.existingAccount == null
                        ? 'Admin Password (min 6 chars)'
                        : 'New Password (leave blank to keep current)',
                    suffixIcon: IconButton(
                      icon: Icon(_hidePass ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _hidePass = !_hidePass),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}

class _ProvisionAdminDialog extends StatefulWidget {
  const _ProvisionAdminDialog({
    required this.store,
    required this.panchayat,
    this.existingAccount,
  });

  final SuperAdminStore store;
  final Panchayat panchayat;
  final PanchayatAdminAccount? existingAccount;

  @override
  State<_ProvisionAdminDialog> createState() => _ProvisionAdminDialogState();
}

class _ProvisionAdminDialogState extends State<_ProvisionAdminDialog> {
  final _form = GlobalKey<FormState>();
  late final _loginId = TextEditingController(
    text: widget.existingAccount?.loginId ??
        (widget.panchayat.adminLoginId.isNotEmpty
            ? widget.panchayat.adminLoginId
            : '${widget.panchayat.id.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '-')}-ADMIN'),
  );
  late final _email = TextEditingController(
    text: widget.existingAccount?.email ?? widget.panchayat.contactEmail,
  );
  late final _fullName = TextEditingController(
    text: widget.existingAccount?.fullName ?? widget.panchayat.contactName,
  );
  final _password = TextEditingController();
  bool _hidePass = true;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    for (final c in [_loginId, _email, _fullName, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = await widget.store.provisionPanchayatAdmin(
      panchayatId: widget.panchayat.id,
      loginId: _loginId.text,
      email: _email.text,
      password: _password.text,
      fullName: _fullName.text,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _err = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Panchayat Admin Login — ${widget.panchayat.name}'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _loginId,
                    decoration: const InputDecoration(labelText: 'Admin Login ID *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Admin Email *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _fullName,
                    decoration: const InputDecoration(labelText: 'Officer Full Name *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePass,
                    validator: (v) {
                      if (widget.existingAccount == null && (v == null || v.trim().length < 6)) {
                        return 'Enter password (min 6 characters)';
                      }
                      if (v != null && v.isNotEmpty && v.trim().length < 6) {
                        return 'Minimum 6 characters';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: widget.existingAccount == null
                          ? 'Password *'
                          : 'Reset Password (optional)',
                      suffixIcon: IconButton(
                        icon: Icon(_hidePass ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _hidePass = !_hidePass),
                      ),
                    ),
                  ),
                  if (_err != null) ...[
                    const SizedBox(height: 12),
                    Text(_err!, style: const TextStyle(color: AppTheme.red, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Save Admin Login'),
          ),
        ],
      );
}

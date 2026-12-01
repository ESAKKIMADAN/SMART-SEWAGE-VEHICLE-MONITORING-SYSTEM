import 'package:material_ui/material_ui.dart';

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
    final result = await showDialog<Panchayat>(
      context: context,
      builder: (_) => _PanchayatDialog(existing: existing, takenIds: widget.store.panchayats.map((p) => p.id).toSet()),
    );
    if (result == null || !mounted) return;
    final err = existing == null
        ? await widget.store.createPanchayat(result)
        : await widget.store.updatePanchayat(result);
    if (!mounted) return;
    showSnack(context, err ?? (existing == null ? 'Panchayat added.' : 'Panchayat updated.'), error: err != null);
  }

  Future<void> _toggle(Panchayat p) async {
    final suspend = p.status == PanchayatStatus.active;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(suspend ? 'Suspend ${p.name}?' : 'Activate ${p.name}?'),
        content: Text(suspend
            ? 'The Panchayat is marked as suspended. Its data is kept.'
            : 'The Panchayat is marked as active again.'),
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
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q) || p.district.toLowerCase().contains(q))
        .toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PageHeader(
        title: 'Panchayat Accounts',
        subtitle: '${store.panchayats.length} registered',
        actions: [
          SearchField(hint: 'Search name or district', onChanged: (v) => setState(() => _query = v)),
          FilledButton.icon(
            onPressed: () => _edit(null),
            icon: const Icon(Icons.add),
            label: const Text('Add Panchayat'),
          ),
        ],
      ),
      DataCard(
        columns: const ['Panchayat', 'District', 'Contact', 'Vehicles', 'Status', 'Actions'],
        rows: [
          for (final p in list)
            DataRow(cells: [
              DataCell(Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(Text(p.district)),
              DataCell(Text([p.contactName, p.contactPhone].where((s) => s.isNotEmpty).join(' · ').isEmpty
                  ? '—'
                  : [p.contactName, p.contactPhone].where((s) => s.isNotEmpty).join(' · '))),
              DataCell(Text('${store.vehicles.where((v) => v.panchayatId == p.id).length}')),
              DataCell(StatusBadge(p.status.label, p.status == PanchayatStatus.active ? Tone.green : Tone.red)),
              DataCell(Row(children: [
                IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(p)),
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

class _PanchayatDialog extends StatefulWidget {
  const _PanchayatDialog({required this.existing, required this.takenIds});
  final Panchayat? existing;
  final Set<String> takenIds;

  @override
  State<_PanchayatDialog> createState() => _PanchayatDialogState();
}

class _PanchayatDialogState extends State<_PanchayatDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _district = TextEditingController(text: widget.existing?.district);
  late final _contact = TextEditingController(text: widget.existing?.contactName);
  late final _phone = TextEditingController(text: widget.existing?.contactPhone);
  late final _email = TextEditingController(text: widget.existing?.contactEmail);

  @override
  void dispose() {
    for (final c in [_name, _district, _contact, _phone, _email]) {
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
    final result = old == null
        ? Panchayat(
            id: _newId(_name.text.trim()),
            name: _name.text.trim(),
            district: _district.text.trim(),
            contactName: _contact.text.trim(),
            contactPhone: _phone.text.trim(),
            contactEmail: _email.text.trim(),
          )
        : old.copyWith(
            name: _name.text.trim(),
            district: _district.text.trim(),
            contactName: _contact.text.trim(),
            contactPhone: _phone.text.trim(),
            contactEmail: _email.text.trim(),
          );
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.existing == null ? 'Add Panchayat' : 'Edit Panchayat'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                    controller: _name, decoration: const InputDecoration(labelText: 'Panchayat name *'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _district, decoration: const InputDecoration(labelText: 'District *'), validator: _required),
                const SizedBox(height: 12),
                TextFormField(controller: _contact, decoration: const InputDecoration(labelText: 'Admin / contact person')),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Contact phone')),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Contact email')),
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

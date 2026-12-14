import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../models/models.dart';

// ---- Formatting --------------------------------------------------------------

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime? d) => d == null ? '—' : '${two(d.day)}/${two(d.month)}/${d.year}';

String fmtDateTime(DateTime? d) => d == null ? '—' : '${fmtDate(d)} ${two(d.hour)}:${two(d.minute)}';

String timeAgo(DateTime? d) {
  if (d == null) return 'never';
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  return '${diff.inDays} d ago';
}

// ---- Status colours ------------------------------------------------------------

class Tone {
  const Tone(this.fg, this.bg);
  final Color fg;
  final Color bg;

  static const green = Tone(AppTheme.green, AppTheme.greenBg);
  static const orange = Tone(AppTheme.orange, AppTheme.orangeBg);
  static const red = Tone(AppTheme.red, AppTheme.redBg);
  static const blue = Tone(AppTheme.blue, AppTheme.blueBg);
  static const slate = Tone(AppTheme.slate, AppTheme.slateBg);
}

Tone tripTone(TripStatus s) => switch (s) {
      TripStatus.completed => Tone.green,
      TripStatus.cancelled => Tone.red,
      TripStatus.assigned => Tone.slate,
      TripStatus.disposalPending => Tone.orange,
      _ => Tone.blue,
    };

Tone vehicleTone(VehicleStatus s) => switch (s) {
      VehicleStatus.onTrip => Tone.blue,
      VehicleStatus.available => Tone.green,
      VehicleStatus.assigned => Tone.slate,
      VehicleStatus.maintenance => Tone.orange,
      VehicleStatus.inactive => Tone.red,
    };

Tone severityTone(AlertSeverity s) => switch (s) {
      AlertSeverity.critical => Tone.red,
      AlertSeverity.warning => Tone.orange,
      AlertSeverity.information => Tone.blue,
    };

Tone verificationTone(Verification v) => switch (v) {
      Verification.approved => Tone.green,
      Verification.rejected => Tone.red,
      Verification.pending => Tone.orange,
    };

// ---- Small widgets ---------------------------------------------------------------

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, this.tone, {super.key});
  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: TextStyle(color: tone.fg, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = Tone.blue,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Tone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: tone.fg),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(value,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppTheme.slate, fontSize: 13)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              if (subtitle != null)
                Text(subtitle!, style: const TextStyle(color: AppTheme.slate)),
            ]),
            if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key, this.icon = Icons.inbox_outlined});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 40, color: AppTheme.slate),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(color: AppTheme.slate)),
          ]),
        ),
      );
}

/// Dropdown used for filters. `null` value means "All".
class FilterDropdown<T> extends StatelessWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 200,
        child: DropdownButtonFormField<T?>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            DropdownMenuItem<T?>(value: null, child: Text('All')),
            for (final e in items.entries) DropdownMenuItem<T?>(value: e.key, child: Text(e.value)),
          ],
          onChanged: onChanged,
        ),
      );
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 260,
        child: TextField(
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search, size: 20),
          ),
        ),
      );
}

/// Horizontally scrollable table inside a card, so wide tables work on small screens.
class DataCard extends StatelessWidget {
  const DataCard({super.key, required this.columns, required this.rows});
  final List<String> columns;
  final List<DataRow> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Card(child: EmptyState('Nothing to show.'));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: c.maxWidth),
            child: DataTable(
              showCheckboxColumn: false,
              headingRowColor: const WidgetStatePropertyAll(AppTheme.slateBg),
              columns: [
                for (final col in columns)
                  DataColumn(label: Text(col, style: const TextStyle(fontWeight: FontWeight.w700))),
              ],
              rows: rows,
            ),
          ),
        ),
      ),
    );
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? AppTheme.red : AppTheme.green,
    ));
}

/// Lays children out in 1, 2, 3 or 4 equal columns depending on available width.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.maxColumns = 3, this.gap = 16});
  final List<Widget> children;
  final int maxColumns;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final fit = c.maxWidth >= 1000 ? 4 : (c.maxWidth >= 640 ? 2 : 1);
        final cols = fit > maxColumns ? maxColumns : fit;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final child in children) SizedBox(width: w, child: child)],
        );
      });
}

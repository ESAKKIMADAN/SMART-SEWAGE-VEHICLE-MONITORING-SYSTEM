import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Clean responsive data table card with built-in empty state.
class DataTableWidget extends StatelessWidget {
  const DataTableWidget({
    super.key,
    required this.columns,
    required this.rows,
    this.emptyTitle = 'No matching records found',
    this.emptySubtitle = 'Try adjusting your search query or active filters.',
    this.emptyIcon = Icons.inbox_outlined,
  });

  final List<DataColumn> columns;
  final List<DataRow> rows;
  final String emptyTitle;
  final String emptySubtitle;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        decoration: BoxDecoration(
          color: AppTheme.mainBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 42, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text(
              emptyTitle,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              emptySubtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.mainBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(AppTheme.contentSectionBg),
                headingTextStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  color: AppTheme.textPrimary,
                ),
                dataTextStyle: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textPrimary,
                ),
                horizontalMargin: 18,
                columnSpacing: 22,
                dataRowMinHeight: 52,
                dataRowMaxHeight: 62,
                columns: columns,
                rows: rows,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

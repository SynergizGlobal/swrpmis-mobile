import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_list.dart';

class IssueTableColumn {
  const IssueTableColumn({
    required this.label,
    required this.minWidth,
    required this.read,
    this.buildCell,
  });

  final String label;
  final double minWidth;
  final String Function(IssueRow row) read;
  final Widget Function(BuildContext context, IssueRow row)? buildCell;
}

List<IssueTableColumn> issueTableColumns({
  required void Function(IssueRow row) onEdit,
}) {
  return <IssueTableColumn>[
    const IssueTableColumn(label: 'Contract', minWidth: 210, read: _contract),
    const IssueTableColumn(
      label: 'Short Description',
      minWidth: 165,
      read: _description,
    ),
    const IssueTableColumn(label: 'Location', minWidth: 120, read: _location),
    const IssueTableColumn(
      label: 'Responsible Organization (Pending with)',
      minWidth: 195,
      read: _department,
    ),
    const IssueTableColumn(
      label: 'Responsible Person (Pending with)',
      minWidth: 185,
      read: _responsible,
    ),
    IssueTableColumn(
      label: 'Issue Status',
      minWidth: 136,
      read: _status,
      buildCell: (BuildContext context, IssueRow row) {
        return IssueStatusBadge(status: row.status);
      },
    ),
    const IssueTableColumn(label: 'Last Update', minWidth: 120, read: _updated),
    IssueTableColumn(
      label: 'Actions',
      minWidth: 92,
      read: _blank,
      buildCell: (BuildContext context, IssueRow row) {
        return _RowAction(row: row, onPressed: () => onEdit(row));
      },
    ),
  ];
}

String _contract(IssueRow row) => row.contract;

String _description(IssueRow row) => row.shortDescription;

String _location(IssueRow row) => row.location;

String _responsible(IssueRow row) => row.responsiblePerson;

String _department(IssueRow row) => row.department;

String _status(IssueRow row) => row.status;

String _updated(IssueRow row) => row.lastUpdate;

String _blank(IssueRow row) => '';

class IssueStatusBadge extends StatelessWidget {
  const IssueStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final String text = status.trim();
    if (text.isEmpty) {
      return Text(
        '—',
        style:
            Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
            ) ??
            const TextStyle(fontSize: 12, height: 1.3),
      );
    }
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final ({Color foreground, Color background}) colors = issueStatusColors(
      text,
      dark: dark,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            text,
            style: TextStyle(
              color: colors.foreground,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

({Color foreground, Color background}) issueStatusColors(
  String status, {
  required bool dark,
}) {
  final String normalized = status.trim().toLowerCase();
  if (normalized == 'to be verified') {
    return dark
        ? (
            foreground: const Color(0xFFFDE68A),
            background: const Color(0x33EAB308),
          )
        : (
            foreground: const Color(0xFF854D0E),
            background: const Color(0xFFFEF9C3),
          );
  }
  if (normalized == 'rejected') {
    return dark
        ? (
            foreground: const Color(0xFFFF8A93),
            background: const Color(0x33EF4444),
          )
        : (
            foreground: AppTheme.railwayRed,
            background: const Color(0xFFFEE2E2),
          );
  }
  if (normalized == 'closed') {
    return dark
        ? (
            foreground: const Color(0xFF34D399),
            background: const Color(0x3310B981),
          )
        : (
            foreground: const Color(0xFF15803D),
            background: const Color(0xFFDCFCE7),
          );
  }
  if (normalized == 'escalated') {
    return dark
        ? (
            foreground: const Color(0xFFFBBF24),
            background: const Color(0x33F59E0B),
          )
        : (
            foreground: const Color(0xFFB45309),
            background: const Color(0xFFFEF3C7),
          );
  }
  if (normalized == 'assigned') {
    return dark
        ? (
            foreground: const Color(0xFFA5B4FC),
            background: const Color(0x336366F1),
          )
        : (
            foreground: const Color(0xFF3730A3),
            background: const Color(0xFFE0E7FF),
          );
  }
  if (normalized == 'raised') {
    return dark
        ? (
            foreground: const Color(0xFF7CC4F5),
            background: const Color(0x332196F3),
          )
        : (
            foreground: const Color(0xFF0B6FB8),
            background: const Color(0xFFE3F2FD),
          );
  }
  return dark
      ? (
          foreground: const Color(0xFFCBD5E1),
          background: const Color(0x3394A3B8),
        )
      : (
          foreground: const Color(0xFF334155),
          background: const Color(0xFFF1F5F9),
        );
}

class IssuesTable extends StatelessWidget {
  const IssuesTable({super.key, required this.rows, required this.onEdit});

  final List<IssueRow> rows;
  final void Function(IssueRow row) onEdit;

  @override
  Widget build(BuildContext context) {
    final List<IssueTableColumn> columns = issueTableColumns(onEdit: onEdit);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double viewport = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 0;
        final _ColumnLayout layout = _ColumnLayout.fit(columns, viewport);
        return TableScrollFrame(
          width: math.max(layout.total, viewport),
          header: _TableHeaderRow(columns: columns, widths: layout.widths),
          itemCount: rows.length,
          itemBuilder: (BuildContext context, int index) {
            return _DataRow(
              row: rows[index],
              columns: columns,
              widths: layout.widths,
              index: index,
            );
          },
        );
      },
    );
  }
}

class _ColumnLayout {
  const _ColumnLayout({required this.widths, required this.total});

  final List<double> widths;
  final double total;

  factory _ColumnLayout.fit(List<IssueTableColumn> columns, double viewport) {
    final double sum = columns.fold<double>(
      0,
      (double total, IssueTableColumn column) => total + column.minWidth,
    );
    if (columns.isEmpty) {
      return const _ColumnLayout(widths: <double>[], total: 0);
    }
    if (!viewport.isFinite || viewport <= 0 || sum >= viewport) {
      return _ColumnLayout(
        widths: columns
            .map((IssueTableColumn column) => column.minWidth)
            .toList(growable: false),
        total: sum,
      );
    }
    final double extra = (viewport - sum) / columns.length;
    return _ColumnLayout(
      widths: columns
          .map((IssueTableColumn column) => column.minWidth + extra)
          .toList(growable: false),
      total: viewport,
    );
  }
}

class _TableHeaderRow extends StatelessWidget {
  const _TableHeaderRow({required this.columns, required this.widths})
    : assert(columns.length == widths.length);

  final List<IssueTableColumn> columns;
  final List<double> widths;

  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.brandPrimary,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < columns.length; i++)
            SizedBox(
              width: widths[i],
              height: _height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    columns[i].label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.row,
    required this.columns,
    required this.widths,
    required this.index,
  });

  final IssueRow row;
  final List<IssueTableColumn> columns;
  final List<double> widths;
  final int index;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color background = index.isEven
        ? (dark ? const Color(0xFF122844) : AppTheme.surfaceLight)
        : (dark ? const Color(0xFF0E1F36) : AppTheme.scaffoldLight);
    final Color line = AppPalette.of(context).borderSubtle;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < columns.length; i++)
            SizedBox(
              width: widths[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: _cell(context, columns[i], dark, i == 0),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    IssueTableColumn column,
    bool dark,
    bool isContract,
  ) {
    if (column.buildCell != null) {
      return column.buildCell!(context, row);
    }
    final String raw = column.read(row).trim();
    final TextStyle style =
        Theme.of(context).textTheme.bodySmall?.copyWith(
          color: isContract
              ? (dark ? const Color(0xFF9DC0F0) : AppTheme.brandPrimary)
              : Theme.of(context).colorScheme.onSurface,
          fontWeight: isContract ? FontWeight.w800 : FontWeight.w600,
          height: 1.3,
        ) ??
        const TextStyle(fontSize: 12, height: 1.3);
    return Text(raw.isEmpty ? '—' : _softBreak(raw), style: style);
  }
}

String _softBreak(String text) {
  return text.replaceAllMapped(RegExp(r'[_/\-]'), (Match match) {
    return '${match[0]}\u200B';
  });
}

class _RowAction extends StatelessWidget {
  const _RowAction({required this.row, required this.onPressed});

  final IssueRow row;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final String statusLower = row.status.trim().toLowerCase();
    final bool isVerify = row.canVerify;
    final bool isViewOnly = row.readonlyForm || statusLower == 'rejected';
    final String label = isVerify
        ? 'Verify'
        : isViewOnly
        ? 'View'
        : 'Edit';
    final Color color = isVerify
        ? (dark ? const Color(0xFF7CC4F5) : AppTheme.brandPrimary)
        : isViewOnly
        ? AppPalette.of(context).mutedText
        : (dark ? const Color(0xFFF0C36A) : const Color(0xFF8A5A00));
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const WidgetStatePropertyAll<Size>(Size(64, 32)),
          padding: const WidgetStatePropertyAll<EdgeInsets>(
            EdgeInsets.symmetric(horizontal: 10),
          ),
          foregroundColor: WidgetStatePropertyAll<Color>(color),
          side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: color)),
          textStyle: const WidgetStatePropertyAll<TextStyle>(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

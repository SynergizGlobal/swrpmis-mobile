import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/widgets/codes_manuals_badges.dart';

const double _kActionColumnMinWidth = 176;

class CodesManualsTableColumn {
  const CodesManualsTableColumn({
    required this.label,
    required this.minWidth,
    required this.read,
    this.buildCell,
  });

  final String label;
  final double minWidth;
  final String Function(CodesManualsItem row, int serial) read;
  final Widget Function(BuildContext context, CodesManualsItem row, int serial)?
      buildCell;
}

List<CodesManualsTableColumn> codesManualsTableColumns({
  required void Function(CodesManualsItem row) onView,
  required void Function(CodesManualsItem row, BuildContext origin) onDownload,
  required String? busyId,
}) {
  return <CodesManualsTableColumn>[
    const CodesManualsTableColumn(
      label: 'S.No.',
      minWidth: 52,
      read: _serial,
    ),
    const CodesManualsTableColumn(
      label: 'Title / Description',
      minWidth: 220,
      read: _title,
    ),
    const CodesManualsTableColumn(
      label: 'Reference Number',
      minWidth: 130,
      read: _reference,
    ),
    CodesManualsTableColumn(
      label: 'Discipline',
      minWidth: 110,
      read: _discipline,
      buildCell: (BuildContext context, CodesManualsItem row, int serial) {
        return CodesManualsDisciplineBadge(discipline: row.discipline);
      },
    ),
    CodesManualsTableColumn(
      label: 'Document Type',
      minWidth: 150,
      read: _documentType,
      buildCell: (BuildContext context, CodesManualsItem row, int serial) {
        return CodesManualsDocumentTypeBadge(documentType: row.documentType);
      },
    ),
    CodesManualsTableColumn(
      label: 'Actions',
      minWidth: _kActionColumnMinWidth,
      read: (_, int serial) => '',
      buildCell: (BuildContext context, CodesManualsItem row, int serial) {
        final bool busy =
            busyId?.endsWith('-${row.id}') == true;
        return _ActionsCell(
          busy: busy,
          onView: () => onView(row),
          onDownload: (BuildContext origin) => onDownload(row, origin),
        );
      },
    ),
  ];
}

String _serial(CodesManualsItem row, int serial) => '$serial';

String _title(CodesManualsItem row, int serial) => row.title;

String _reference(CodesManualsItem row, int serial) => row.referenceNumber;

String _discipline(CodesManualsItem row, int serial) => row.discipline;

String _documentType(CodesManualsItem row, int serial) => row.documentType;

class CodesManualsTable extends StatelessWidget {
  const CodesManualsTable({
    super.key,
    required this.items,
    required this.serialOffset,
    required this.onView,
    required this.onDownload,
    this.busyId,
  });

  final List<CodesManualsItem> items;
  final int serialOffset;
  final void Function(CodesManualsItem row) onView;
  final void Function(CodesManualsItem row, BuildContext origin) onDownload;
  final String? busyId;

  @override
  Widget build(BuildContext context) {
    final List<CodesManualsTableColumn> columns = codesManualsTableColumns(
      onView: onView,
      onDownload: onDownload,
      busyId: busyId,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double viewport = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 0;
          final _ColumnLayout layout = _ColumnLayout.fit(columns, viewport);
          return TableScrollFrame(
            width: math.max(layout.total, viewport),
            header: _TableHeaderRow(columns: columns, widths: layout.widths),
            itemCount: items.length,
            itemBuilder: (BuildContext context, int index) {
              final CodesManualsItem row = items[index];
              final int serial = serialOffset + index + 1;
              return _DataRow(
                row: row,
                serial: serial,
                columns: columns,
                widths: layout.widths,
                index: index,
              );
            },
          );
        },
      ),
    );
  }
}

class _ColumnLayout {
  const _ColumnLayout({required this.widths, required this.total});

  final List<double> widths;
  final double total;

  factory _ColumnLayout.fit(
    List<CodesManualsTableColumn> columns,
    double viewport,
  ) {
    final double sum = columns.fold<double>(
      0,
      (double total, CodesManualsTableColumn column) => total + column.minWidth,
    );
    if (columns.isEmpty) {
      return const _ColumnLayout(widths: <double>[], total: 0);
    }
    if (!viewport.isFinite || viewport <= 0 || sum >= viewport) {
      return _ColumnLayout(
        widths: columns
            .map((CodesManualsTableColumn column) => column.minWidth)
            .toList(growable: false),
        total: sum,
      );
    }
    final double extra = (viewport - sum) / columns.length;
    return _ColumnLayout(
      widths: columns
          .map((CodesManualsTableColumn column) => column.minWidth + extra)
          .toList(growable: false),
      total: viewport,
    );
  }
}

class _TableHeaderRow extends StatelessWidget {
  const _TableHeaderRow({required this.columns, required this.widths})
      : assert(columns.length == widths.length);

  final List<CodesManualsTableColumn> columns;
  final List<double> widths;

  static const double _height = 48;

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
                padding: const EdgeInsets.symmetric(horizontal: 10),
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
    required this.serial,
    required this.columns,
    required this.widths,
    required this.index,
  });

  final CodesManualsItem row;
  final int serial;
  final List<CodesManualsTableColumn> columns;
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: _cell(context, columns[i]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, CodesManualsTableColumn column) {
    if (column.buildCell != null) {
      return column.buildCell!(context, row, serial);
    }
    final String raw = column.read(row, serial).trim();
    final TextStyle style = Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
            ) ??
        const TextStyle(fontSize: 12, height: 1.3);
    return Text(
      raw.isEmpty ? '—' : _softBreak(raw),
      style: style,
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _ActionsCell extends StatelessWidget {
  const _ActionsCell({
    required this.busy,
    required this.onView,
    required this.onDownload,
  });

  final bool busy;
  final VoidCallback onView;
  final void Function(BuildContext origin) onDownload;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    if (busy) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2, color: accent),
        ),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: <Widget>[
        _CompactActionButton(
          icon: Icons.visibility_outlined,
          label: 'View',
          onPressed: onView,
        ),
        Builder(
          builder: (BuildContext buttonContext) {
            return _CompactActionButton(
              icon: Icons.download_rounded,
              label: 'Download',
              onPressed: () => onDownload(buttonContext),
            );
          },
        ),
      ],
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  const _CompactActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      style: OutlinedButton.styleFrom(
        foregroundColor: accent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        side: BorderSide(color: accent.withValues(alpha: 0.7)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

String _softBreak(String text) {
  return text.replaceAllMapped(RegExp(r'[_/\-]'), (Match match) {
    return '${match[0]}\u200B';
  });
}
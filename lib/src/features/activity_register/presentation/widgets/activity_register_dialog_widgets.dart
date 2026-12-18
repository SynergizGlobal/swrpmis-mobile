import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';

class ActivityRegisterDialogHeader extends StatelessWidget {
  const ActivityRegisterDialogHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.onClose,
  });

  final IconData icon;
  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color bar =
        theme.appBarTheme.backgroundColor ?? AppTheme.brandPrimary;
    return Material(
      color: bar,
      child: Row(
        children: <Widget>[
          const SizedBox(width: 12),
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                title,
                maxLines: 2,
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 15,
                  height: 1.2,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Fixed-width columns that scroll sideways when the card is narrower.
class ActivityRegisterGrid extends StatelessWidget {
  const ActivityRegisterGrid({
    super.key,
    required this.columnWidths,
    required this.headers,
    required this.rows,
    this.headerCells,
  });

  final List<double> columnWidths;
  final List<String> headers;

  /// When set, used instead of plain [headers] text (e.g. select-all checkbox).
  final List<Widget>? headerCells;
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double content = columnWidths.fold<double>(
          0,
          (double sum, double width) => sum + width,
        );
        final double viewport = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : content;
        final double scale = content <= 0 || viewport <= content
            ? 1
            : viewport / content;
        final List<double> widths = <double>[
          for (final double width in columnWidths) width * scale,
        ];
        final double tableWidth = widths.fold<double>(
          0,
          (double sum, double width) => sum + width,
        );
        final double hostWidth = viewport > tableWidth ? viewport : tableWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          child: SizedBox(width: hostWidth, child: _table(context, widths)),
        );
      },
    );
  }

  Widget _table(BuildContext context, List<double> widths) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color border = dark
        ? const Color(0xFF2A4A6E)
        : const Color(0xFFD6DEE8);
    final Color zebra = dark
        ? const Color(0xFF14365C)
        : const Color(0xFFF4F7FB);
    final Color base = dark ? const Color(0xFF0E1F36) : Colors.white;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _line(
              context,
              widths: widths,
              color: AppTheme.dataTableHeaderFill,
              border: border,
              header: true,
              cells:
                  headerCells ??
                  <Widget>[
                    for (final String header in headers)
                      Text(
                        header,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                  ],
            ),
            for (int index = 0; index < rows.length; index++)
              _line(
                context,
                widths: widths,
                color: index.isOdd ? zebra : base,
                border: border,
                header: false,
                cells: rows[index],
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(
    BuildContext context, {
    required List<double> widths,
    required Color color,
    required Color border,
    required bool header,
    required List<Widget> cells,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int index = 0; index < widths.length; index++)
            SizedBox(
              width: widths[index],
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: header ? 8 : 7,
                ),
                child: index < cells.length
                    ? cells[index]
                    : const SizedBox.shrink(),
              ),
            ),
        ],
      ),
    );
  }
}

Widget activityRegisterGridText(
  BuildContext context,
  String text, {
  TextAlign align = TextAlign.left,
  FontWeight weight = FontWeight.w600,
}) {
  return Text(
    text,
    textAlign: align,
    style: Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(fontWeight: weight, height: 1.3),
  );
}

class ActivityRegisterDetailCard extends StatelessWidget {
  const ActivityRegisterDetailCard({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final AppPalette palette = AppPalette.of(context);
    final Color titleColor = dark
        ? const Color(0xFF93C5FD)
        : AppTheme.brandPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: titleColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

Widget activityRegisterInfoLine(
  BuildContext context,
  String label,
  String value,
) {
  final AppPalette palette = AppPalette.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.3,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

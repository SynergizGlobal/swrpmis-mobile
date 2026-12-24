import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_parse.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_dialog_widgets.dart';

const String activityRegisterRevisionsTitle =
    'See Revisions - Activity Audit History';

Future<void> showActivityRegisterRevisionsDialog(
  BuildContext context, {
  required ActivityRow activity,
  required List<ActivityRevision> revisions,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (BuildContext dialogContext) {
      return ActivityRegisterRevisionsDialog(
        activity: activity,
        revisions: revisions,
      );
    },
  );
}

class ActivityRegisterRevisionsDialog extends StatelessWidget {
  const ActivityRegisterRevisionsDialog({
    super.key,
    required this.activity,
    required this.revisions,
  });

  final ActivityRow activity;
  final List<ActivityRevision> revisions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double maxWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 980;
          final double maxHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 700;
          final bool phone = maxWidth < 700;
          return SizedBox(
            width: maxWidth > 980 ? 980 : maxWidth,
            height: phone ? maxHeight : (maxHeight > 740 ? 740 : maxHeight),
            child: ActivityRegisterRevisionsPanel(
              activity: activity,
              revisions: revisions,
              onClose: () => Navigator.of(context).pop(),
            ),
          );
        },
      ),
    );
  }
}

class ActivityRegisterRevisionsPanel extends StatelessWidget {
  const ActivityRegisterRevisionsPanel({
    super.key,
    required this.activity,
    required this.revisions,
    required this.onClose,
  });

  final ActivityRow activity;
  final List<ActivityRevision> revisions;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final List<ActivityRevisionLine> lines = flattenActivityRegisterRevisions(
      revisions,
    );
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ActivityRegisterDialogHeader(
          icon: Icons.history_rounded,
          title: activityRegisterRevisionsTitle,
          onClose: onClose,
        ),
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _subtitle(context),
                const SizedBox(height: 10),
                if (lines.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'No revisions recorded.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppPalette.of(context).mutedText,
                      ),
                    ),
                  )
                else
                  ActivityRegisterGrid(
                    columnWidths: const <double>[
                      64,
                      150,
                      110,
                      140,
                      130,
                      220,
                      180,
                    ],
                    headers: const <String>[
                      'Rev.',
                      'Change Date & Time',
                      'Changed By',
                      'Fields Changed',
                      'Previous Value',
                      'Revised Value',
                      'Reason',
                    ],
                    rows: <List<Widget>>[
                      for (final ActivityRevisionLine line in lines)
                        _row(context, line),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: onClose,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(88, 36),
              ),
              child: const Text('Close'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _subtitle(BuildContext context) {
    final String code = activity.taskCode.trim();
    final String name = activity.activityName.trim();
    final String heading = <String>[
      code,
      name,
    ].where((String part) => part.isNotEmpty).join(' - ');
    final String component = activityRegisterComponentSummary(
      component: activity.component,
      componentId: activity.componentId,
    );
    final String unit = activity.unit.trim().isEmpty
        ? '-'
        : activity.unit.trim();
    final TextStyle? base = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(height: 1.35);
    final TextStyle bold = (base ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.w800,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: <InlineSpan>[
          TextSpan(text: heading.isEmpty ? '-' : heading, style: bold),
          TextSpan(text: '    Component: $component    Unit: $unit'),
        ],
      ),
    );
  }

  List<Widget> _row(BuildContext context, ActivityRevisionLine line) {
    return <Widget>[
      _revBadge(line),
      activityRegisterGridText(
        context,
        activityRegisterShownDateTime(line.changedAt),
        align: TextAlign.center,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(line.changedBy),
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(line.field),
        weight: FontWeight.w700,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownValue(line.previousValue),
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownValue(line.revisedValue),
      ),
      activityRegisterGridText(context, activityRegisterShownText(line.reason)),
    ];
  }

  Widget _revBadge(ActivityRevisionLine line) {
    final bool newest = line.newest;
    final Color fill = newest
        ? const Color(0xFFD1FAE5)
        : const Color(0xFFE5E7EB);
    final Color fg = newest ? const Color(0xFF047857) : const Color(0xFF6B7280);
    return Align(
      alignment: Alignment.center,
      child: DecoratedBox(
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Center(
            child: Text(
              line.revLabel,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

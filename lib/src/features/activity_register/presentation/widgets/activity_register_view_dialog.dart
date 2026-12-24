import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_dialog_widgets.dart';

const String activityRegisterViewTitle = 'View - Activity Details';

Future<void> showActivityRegisterViewDialog(
  BuildContext context, {
  required ActivityRow activity,
  required List<ActivityLinkedRfi> rfis,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (BuildContext dialogContext) {
      return ActivityRegisterViewDialog(activity: activity, rfis: rfis);
    },
  );
}

class ActivityRegisterViewDialog extends StatelessWidget {
  const ActivityRegisterViewDialog({
    super.key,
    required this.activity,
    required this.rfis,
  });

  final ActivityRow activity;
  final List<ActivityLinkedRfi> rfis;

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
            child: ActivityRegisterViewPanel(
              activity: activity,
              rfis: rfis,
              onClose: () => Navigator.of(context).pop(),
            ),
          );
        },
      ),
    );
  }
}

class ActivityRegisterViewPanel extends StatefulWidget {
  const ActivityRegisterViewPanel({
    super.key,
    required this.activity,
    required this.rfis,
    required this.onClose,
  });

  final ActivityRow activity;
  final List<ActivityLinkedRfi> rfis;
  final VoidCallback onClose;

  @override
  State<ActivityRegisterViewPanel> createState() =>
      _ActivityRegisterViewPanelState();
}

class _ActivityRegisterViewPanelState extends State<ActivityRegisterViewPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color label = theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ActivityRegisterDialogHeader(
          icon: Icons.visibility_outlined,
          title: activityRegisterViewTitle,
          onClose: widget.onClose,
        ),
        Material(
          color: theme.colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: label,
            unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
            indicatorColor: label,
            indicatorWeight: 2,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: <Widget>[
              const Tab(text: 'Activity Details'),
              const Tab(text: 'Progress & Actuals'),
              Tab(text: 'Linked RFIs (${widget.rfis.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: <Widget>[
              _DetailsTab(activity: widget.activity),
              _ProgressTab(activity: widget.activity),
              _LinkedRfisTab(activity: widget.activity, rfis: widget.rfis),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: widget.onClose,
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
}

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({required this.activity});

  final ActivityRow activity;

  @override
  Widget build(BuildContext context) {
    return _TwoCards(
      left: ActivityRegisterDetailCard(
        title: 'Activity Information',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            activityRegisterInfoLine(
              context,
              'Task Code',
              activityRegisterShownText(activity.taskCode),
            ),
            activityRegisterInfoLine(
              context,
              'Structure',
              activityRegisterShownText(activity.structure),
            ),
            activityRegisterInfoLine(
              context,
              'Component',
              activityRegisterShownText(activity.component),
            ),
            activityRegisterInfoLine(
              context,
              'Component Id',
              activityRegisterShownText(activity.componentId),
            ),
            activityRegisterInfoLine(
              context,
              'Activity Name',
              activityRegisterShownText(activity.activityName),
            ),
            activityRegisterInfoLine(
              context,
              'Unit',
              activityRegisterShownText(activity.unit),
            ),
            activityRegisterInfoLine(
              context,
              'Weightage',
              activityRegisterShownScope(activity.weightage),
            ),
            activityRegisterInfoLine(
              context,
              'Current Scope',
              activityRegisterShownScope(activity.scope),
            ),
          ],
        ),
      ),
      right: _ScheduleCard(activity: activity),
    );
  }
}

class _ProgressTab extends StatelessWidget {
  const _ProgressTab({required this.activity});

  final ActivityRow activity;

  @override
  Widget build(BuildContext context) {
    return _TwoCards(
      left: ActivityRegisterDetailCard(
        title: 'Progress & Actuals',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            activityRegisterInfoLine(
              context,
              'Actual Start',
              activityRegisterShownDate(activity.actualStart),
            ),
            activityRegisterInfoLine(
              context,
              'Actual Finish',
              activityRegisterShownDate(activity.actualFinish),
            ),
            activityRegisterInfoLine(
              context,
              'Actual Quantity',
              activityRegisterQuantityWithUnit(
                activity.completed,
                activity.unit,
              ),
            ),
            activityRegisterInfoLine(
              context,
              'Completion %',
              activityRegisterCompletionLabel(activity),
            ),
            activityRegisterInfoLine(
              context,
              'Balance Quantity',
              activityRegisterQuantityWithUnit(activity.balance, activity.unit),
            ),
            activityRegisterInfoLine(
              context,
              'Progress Entries',
              '${activity.progressCount}',
            ),
          ],
        ),
      ),
      right: _ScheduleCard(activity: activity),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.activity});

  final ActivityRow activity;

  @override
  Widget build(BuildContext context) {
    final String scope = activityRegisterShownScope(activity.scope);
    final String completed = activityRegisterScopeLabel(activity.completed);
    return ActivityRegisterDetailCard(
      title: 'Scope & Schedule',
      child: ActivityRegisterGrid(
        columnWidths: const <double>[112, 108, 140, 88],
        headers: const <String>[
          'Parameter',
          'Baseline',
          'Expected (Current)',
          'Actual',
        ],
        rows: <List<Widget>>[
          _scheduleRow(context, 'Scope (Qty)', '-', scope, completed),
          _scheduleRow(
            context,
            'Start Date',
            activityRegisterShownDate(activity.baselineStart),
            activityRegisterShownDate(activity.expectedStart),
            activityRegisterShownDate(activity.actualStart),
          ),
          _scheduleRow(
            context,
            'Finish Date',
            activityRegisterShownDate(activity.baselineFinish),
            activityRegisterShownDate(activity.expectedFinish),
            activityRegisterShownDate(activity.actualFinish),
          ),
        ],
      ),
    );
  }

  List<Widget> _scheduleRow(
    BuildContext context,
    String parameter,
    String baseline,
    String expected,
    String actual,
  ) {
    return <Widget>[
      activityRegisterGridText(context, parameter, weight: FontWeight.w700),
      activityRegisterGridText(context, baseline, align: TextAlign.center),
      activityRegisterGridText(context, expected, align: TextAlign.center),
      activityRegisterGridText(context, actual, align: TextAlign.center),
    ];
  }
}

class _LinkedRfisTab extends StatelessWidget {
  const _LinkedRfisTab({required this.activity, required this.rfis});

  final ActivityRow activity;
  final List<ActivityLinkedRfi> rfis;

  @override
  Widget build(BuildContext context) {
    if (rfis.isEmpty) {
      return Center(
        child: Text(
          'No linked RFIs.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppPalette.of(context).mutedText,
          ),
        ),
      );
    }
    final String unit = activity.unit.trim();
    final String qtyHeader = unit.isEmpty ? 'Qty' : 'Qty ($unit)';
    return SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: ActivityRegisterGrid(
        columnWidths: const <double>[56, 220, 124, 118, 120, 110, 96, 140, 100],
        headers: <String>[
          'S. No.',
          'RFI ID',
          'Inspection Date',
          'Closed Date',
          'Inspected By',
          'Closed By',
          qtyHeader,
          'Remarks',
          'Status',
        ],
        rows: <List<Widget>>[
          for (int index = 0; index < rfis.length; index++)
            _rfiRow(context, index + 1, rfis[index]),
        ],
      ),
    );
  }

  List<Widget> _rfiRow(
    BuildContext context,
    int serial,
    ActivityLinkedRfi rfi,
  ) {
    final String status = activityRegisterShownText(
      activityRegisterRfiStatusLabel(rfi.status),
    );
    final String qty = rfi.quantity == null
        ? '-'
        : activityRegisterScopeLabel(rfi.quantity);
    return <Widget>[
      activityRegisterGridText(context, '$serial', align: TextAlign.center),
      activityRegisterGridText(
        context,
        activityRegisterShownText(
          rfi.rfiNumber.isEmpty ? '${rfi.rfiId}' : rfi.rfiNumber,
        ),
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownDate(rfi.inspectionDate),
        align: TextAlign.center,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownDate(rfi.closedDate),
        align: TextAlign.center,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(rfi.inspectedBy),
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(rfi.closedBy),
      ),
      activityRegisterGridText(context, qty, align: TextAlign.center),
      activityRegisterGridText(context, activityRegisterShownText(rfi.remarks)),
      activityRegisterGridText(context, status, weight: FontWeight.w800),
    ];
  }
}

class _TwoCards extends StatelessWidget {
  const _TwoCards({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool stack = constraints.maxWidth < 680;
        return SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: stack
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[left, const SizedBox(height: 10), right],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: left),
                    const SizedBox(width: 12),
                    Expanded(child: right),
                  ],
                ),
        );
      },
    );
  }
}

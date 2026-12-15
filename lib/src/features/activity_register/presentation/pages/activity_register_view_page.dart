import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class ActivityRegisterViewPage extends ConsumerStatefulWidget {
  const ActivityRegisterViewPage({super.key, required this.activityId});

  static const String routeName = 'forms-activity-register-view';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId';
  }

  final int activityId;

  @override
  ConsumerState<ActivityRegisterViewPage> createState() =>
      _ActivityRegisterViewPageState();
}

class _ActivityRegisterViewPageState
    extends ConsumerState<ActivityRegisterViewPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  ActivityRow? _activity;
  List<ActivityLinkedRfi> _rfis = const <ActivityLinkedRfi>[];
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ActivityRegisterRemoteDataSource source = ref.read(
        activityRegisterRemoteDataSourceProvider,
      );
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchActivity(widget.activityId),
        source.fetchLinkedRfis(widget.activityId),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _activity = results[0] as ActivityRow;
        _rfis = results[1] as List<ActivityLinkedRfi>;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ActivityRow? activity = _activity;
    final String title = activity == null || activity.taskCode.isEmpty
        ? 'Activity'
        : activity.taskCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: <Widget>[
            const Tab(text: 'Activity Details'),
            const Tab(text: 'Progress & Actuals'),
            Tab(text: 'Linked RFIs (${_rfis.length})'),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: _loading),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _error is DioException
                    ? userFriendlyErrorMessage(_error! as DioException)
                    : _error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final ActivityRow? activity = _activity;
    if (activity == null) {
      return const SizedBox.shrink();
    }
    return TabBarView(
      controller: _tabs,
      children: <Widget>[
        _DetailsTab(activity: activity),
        _ProgressTab(activity: activity),
        _LinkedRfisTab(rfis: _rfis),
      ],
    );
  }
}

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({required this.activity});

  final ActivityRow activity;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        _Section(
          title: 'Identity',
          children: <Widget>[
            _row(context, 'Task Code', activity.taskCode),
            _row(context, 'Component', activity.component),
            _row(context, 'Component Id', activity.componentId),
            _row(context, 'Activity Name', activity.activityName),
            _row(context, 'Unit', activity.unit),
            _row(
              context,
              'Scope',
              activityRegisterQuantityLabel(activity.scope),
            ),
            _row(context, 'Structure Type', activity.structureType),
            _row(context, 'Structure', activity.structure),
            _row(context, 'Status', activity.status),
          ],
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Dates',
          children: <Widget>[
            _triple(
              context,
              label: 'Start',
              baseline: activity.baselineStart,
              expected: activity.expectedStart,
              actual: activity.actualStart,
            ),
            _triple(
              context,
              label: 'Finish',
              baseline: activity.baselineFinish,
              expected: activity.expectedFinish,
              actual: activity.actualFinish,
            ),
            _row(
              context,
              'Last Updated',
              activityRegisterDisplayDateTime(activity.lastUpdatedOn),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProgressTab extends StatelessWidget {
  const _ProgressTab({required this.activity});

  final ActivityRow activity;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        _Section(
          title: 'Progress & Actuals',
          children: <Widget>[
            _row(
              context,
              'Actual Start',
              activityRegisterDisplayDate(activity.actualStart),
            ),
            _row(
              context,
              'Actual Finish',
              activityRegisterDisplayDate(activity.actualFinish),
            ),
            _row(
              context,
              'Completed',
              activityRegisterQuantityLabel(activity.completed),
            ),
            _row(
              context,
              'Completion %',
              activity.completionPercent.toStringAsFixed(2),
            ),
            _row(
              context,
              'Balance',
              activityRegisterQuantityLabel(activity.balance),
            ),
            _row(context, 'Progress Entries', '${activity.progressCount}'),
          ],
        ),
      ],
    );
  }
}

class _LinkedRfisTab extends StatelessWidget {
  const _LinkedRfisTab({required this.rfis});

  final List<ActivityLinkedRfi> rfis;

  @override
  Widget build(BuildContext context) {
    if (rfis.isEmpty) {
      return const Center(child: Text('No linked RFIs.'));
    }
    final AppPalette palette = AppPalette.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: rfis.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        final ActivityLinkedRfi rfi = rfis[index];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.cardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        rfi.rfiNumber.isEmpty
                            ? 'RFI ${rfi.rfiId}'
                            : rfi.rfiNumber,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _InfoChip(
                      label: activityRegisterRfiStatusLabel(rfi.status),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _row(
                  context,
                  'Inspection Date',
                  activityRegisterDisplayDate(rfi.inspectionDate),
                ),
                _row(
                  context,
                  'Closed Date',
                  activityRegisterDisplayDate(rfi.closedDate),
                ),
                _row(context, 'Inspected By', rfi.inspectedBy),
                _row(context, 'Closed By', rfi.closedBy),
                _row(
                  context,
                  'Quantity',
                  activityRegisterQuantityLabel(rfi.quantity),
                ),
                _row(context, 'Remarks', rfi.remarks),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? const Color(0x332563EB) : const Color(0xFFDBEAFE),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            color: dark ? const Color(0xFF93C5FD) : const Color(0xFF1E3A8A),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

Widget _row(BuildContext context, String label, String value) {
  final AppPalette palette = AppPalette.of(context);
  final String display = value.trim().isEmpty ? '—' : value.trim();
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            display,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _triple(
  BuildContext context, {
  required String label,
  required String baseline,
  required String expected,
  required String actual,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: _mini(
                context,
                'Baseline',
                activityRegisterDisplayDate(baseline),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _mini(
                context,
                'Expected',
                activityRegisterDisplayDate(expected),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _mini(
                context,
                'Actual',
                activityRegisterDisplayDate(actual),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _mini(BuildContext context, String label, String value) {
  final AppPalette palette = AppPalette.of(context);
  return DecoratedBox(
    decoration: BoxDecoration(
      color: palette.fieldFill,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: palette.borderSubtle),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

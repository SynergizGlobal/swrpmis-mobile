import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_delete_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_revisions_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_view_dialog.dart';

ActivityRow _activity() {
  return const ActivityRow(
    activityId: 3718,
    taskCode: 'BLKT_S1_BLKT_SS1',
    component: 'Blanketing',
    componentId: 'CH 25400 to CH 26000',
    activityName: 'Blanketing',
    unit: 'Cum',
    scope: 2362.7,
    completed: 0,
    weightage: 995.3,
    baselineStart: '2026-07-26',
    baselineFinish: '2026-11-22',
    expectedStart: '2026-07-26',
    expectedFinish: '2026-11-22',
    actualStart: '',
    actualFinish: '',
    lastUpdatedOn: '2026-12-17T22:43:30',
    status: 'Active',
    progressCount: 0,
    structureType: 'Blanketing',
    structure: 'CH 25400 to CH 34000',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context) show, {
    Size surface = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () => show(context),
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('view dialog shows the three tabs and computed progress', (
    WidgetTester tester,
  ) async {
    await open(tester, (BuildContext context) {
      showActivityRegisterViewDialog(
        context,
        activity: _activity(),
        rfis: const <ActivityLinkedRfi>[
          ActivityLinkedRfi(
            rfiId: 8158,
            rfiNumber: 'RFI_W_BLKT_S1_BLKT_SS1_0001',
            inspectionDate: '2026-12-17',
            closedDate: '',
            inspectedBy: '',
            closedBy: '',
            quantity: 140,
            remarks: 'Testing',
            status: 'CREATED',
          ),
        ],
      );
    });

    expect(find.text('View - Activity Details'), findsOneWidget);
    expect(find.text('Activity Information'), findsOneWidget);
    expect(find.text('CH 25400 to CH 34000'), findsOneWidget);
    expect(find.text('2,362.7'), findsWidgets);
    expect(find.text('995.3'), findsOneWidget);
    expect(find.text('26-Jul-2026'), findsWidgets);
    expect(find.text('Linked RFIs (1)'), findsOneWidget);

    await tester.ensureVisible(find.text('Progress & Actuals'));
    await tester.tap(find.text('Progress & Actuals'));
    await tester.pumpAndSettle();
    expect(find.text('0.00 %'), findsOneWidget);
    expect(find.text('0 Cum'), findsOneWidget);
    expect(find.text('2,362.7 Cum'), findsOneWidget);

    await tester.ensureVisible(find.text('Linked RFIs (1)'));
    await tester.tap(find.text('Linked RFIs (1)'));
    await tester.pumpAndSettle();
    expect(find.text('RFI_W_BLKT_S1_BLKT_SS1_0001'), findsOneWidget);
    expect(find.text('CREATED'), findsOneWidget);
    expect(find.text('Testing'), findsOneWidget);
    expect(find.text('17-Dec-2026'), findsOneWidget);
    expect(find.text('No linked RFIs.'), findsNothing);
  });

  testWidgets('view dialog lays out side by side on a wide screen', (
    WidgetTester tester,
  ) async {
    await open(tester, (BuildContext context) {
      showActivityRegisterViewDialog(
        context,
        activity: _activity(),
        rfis: const <ActivityLinkedRfi>[],
      );
    }, surface: const Size(1100, 800));

    expect(find.text('View - Activity Details'), findsOneWidget);
    expect(find.text('Activity Information'), findsOneWidget);
    expect(find.text('Scope & Schedule'), findsOneWidget);
    expect(find.text('Linked RFIs (0)'), findsOneWidget);

    await tester.tap(find.text('Linked RFIs (0)'));
    await tester.pumpAndSettle();
    expect(find.text('No linked RFIs.'), findsOneWidget);
  });

  testWidgets('revisions dialog lists one row per change with R3 highlighted', (
    WidgetTester tester,
  ) async {
    await open(tester, (BuildContext context) {
      showActivityRegisterRevisionsDialog(
        context,
        activity: _activity(),
        revisions: const <ActivityRevision>[
          ActivityRevision(
            revisionNo: 1,
            changedAt: '2026-08-13T12:27:00',
            changedBy: 'Nihal',
            action: 'CREATE',
            changes: <ActivityRevisionChange>[
              ActivityRevisionChange(
                field: 'Initial Creation',
                oldValue: '',
                newValue:
                    'Unit: Cum, Scope: 2362.50, BL: 2026-07-26 to 2026-11-22',
              ),
            ],
            reason: 'Activity added from approved baseline (P6 upload)',
          ),
          ActivityRevision(
            revisionNo: 3,
            changedAt: '2026-12-17T22:43:30',
            changedBy: 'Nihal',
            action: 'EDIT',
            changes: <ActivityRevisionChange>[
              ActivityRevisionChange(
                field: 'Scope',
                oldValue: '2362.6',
                newValue: '2362.7',
              ),
            ],
            reason: 'testing',
          ),
        ],
      );
    });

    expect(find.text('See Revisions - Activity Audit History'), findsOneWidget);
    expect(
      find.textContaining('BLKT_S1_BLKT_SS1 - Blanketing'),
      findsOneWidget,
    );
    expect(find.text('R3'), findsOneWidget);
    expect(find.text('R1'), findsOneWidget);
    expect(find.text('Initial Creation'), findsOneWidget);
    expect(find.text('17-Dec-2026 22:43'), findsOneWidget);
    expect(find.text('2362.7'), findsOneWidget);
  });

  testWidgets('delete requires a reason before calling the API', (
    WidgetTester tester,
  ) async {
    String? sent;
    await open(tester, (BuildContext context) {
      showActivityRegisterDeleteDialog(
        context,
        activity: _activity(),
        onDelete: (String reason) async {
          sent = reason;
          return 'Activity deleted successfully';
        },
      );
    });

    expect(find.text('Delete Activity'), findsWidgets);
    expect(
      find.text('Are you sure you want to delete this activity?'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Blanketing (CH 25400 to CH 26000)'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('activity-register-delete-confirm')));
    await tester.pump();
    expect(sent, isNull);
    expect(find.text('Reason for deletion is required'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('activity-register-delete-reason')),
      'testing ---',
    );
    await tester.tap(find.byKey(const Key('activity-register-delete-confirm')));
    await tester.pumpAndSettle();
    expect(sent, 'testing ---');
  });
}

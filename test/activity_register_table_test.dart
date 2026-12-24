import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_cell_edit_sheet.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_table.dart';

ActivityRow _row() {
  return const ActivityRow(
    activityId: 7,
    taskCode: 'BLKT_S1_BLKT_SS1',
    component: 'Blanketing',
    componentId: 'CH 25400 to CH 26000',
    activityName: 'Blanketing',
    unit: 'Cum',
    scope: 2362.5,
    completed: 0,
    weightage: null,
    baselineStart: '2026-07-26',
    baselineFinish: '2026-11-22',
    expectedStart: '2026-07-26',
    expectedFinish: '2026-11-22',
    actualStart: '',
    actualFinish: '',
    lastUpdatedOn: '2026-08-13T12:53:00',
    status: 'Active',
    progressCount: 0,
    structureType: '',
    structure: '',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ActivityRegisterPermissions editRights = ActivityRegisterPermissions(
    canView: true,
    canEdit: true,
    canDelete: true,
    canClearActuals: true,
  );
  const ActivityRegisterPermissions viewOnly = ActivityRegisterPermissions(
    canView: true,
    canEdit: false,
    canDelete: false,
    canClearActuals: false,
  );

  Future<void> pumpTable(
    WidgetTester tester, {
    required ActivityRegisterPermissions permissions,
    void Function(ActivityRow row, ActivityRegisterCellField field)? onCellEdit,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ActivityRegisterTable(
            rows: <ActivityRow>[_row()],
            columns: activityRegisterTableColumns(
              permissions: permissions,
              onAction: (_, _) {},
              onCellEdit: onCellEdit,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('edit user sees pencils, calendars, and web formatting', (
    WidgetTester tester,
  ) async {
    ActivityRegisterCellField? tapped;
    await pumpTable(
      tester,
      permissions: editRights,
      onCellEdit: (_, ActivityRegisterCellField field) => tapped = field,
    );

    expect(find.text('2,362.5'), findsOneWidget);
    expect(find.text('26-Jul-2026'), findsNWidgets(2));
    expect(find.text('22-Nov-2026'), findsNWidgets(2));
    expect(find.text('13-Aug-2026 12:53'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.calendar_today_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Edit unit'));
    await tester.pump();
    expect(tapped, ActivityRegisterCellField.unit);

    await tester.tap(find.byTooltip('Edit current scope'));
    await tester.pump();
    expect(tapped, ActivityRegisterCellField.scope);

    await tester.tap(find.byTooltip('Edit expected finish'));
    await tester.pump();
    expect(tapped, ActivityRegisterCellField.expectedFinish);
  });

  testWidgets('view-only user has no unit, scope, or date icons', (
    WidgetTester tester,
  ) async {
    await pumpTable(tester, permissions: viewOnly, onCellEdit: (_, _) {});

    expect(find.text('Cum'), findsOneWidget);
    expect(find.text('2,362.5'), findsOneWidget);
    expect(find.text('26-Jul-2026'), findsNWidgets(2));
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.calendar_today_outlined), findsNothing);
    expect(find.byTooltip('Edit unit'), findsNothing);
  });

  testWidgets('scope sheet saves the full edit payload', (
    WidgetTester tester,
  ) async {
    ActivityEditDraft? saved;
    const ActivityRow original = ActivityRow(
      activityId: 7,
      taskCode: 'BLKT_S1_BLKT_SS1',
      component: 'Blanketing',
      componentId: 'CH 1',
      activityName: 'Blanketing',
      unit: '%',
      scope: 100,
      completed: 40,
      weightage: null,
      baselineStart: '2026-07-26',
      baselineFinish: '2026-11-22',
      expectedStart: '2026-07-26',
      expectedFinish: '2026-11-22',
      actualStart: '',
      actualFinish: '',
      lastUpdatedOn: '',
      status: 'Active',
      progressCount: 0,
      structureType: '',
      structure: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () {
                  showActivityRegisterCellEditSheet(
                    context,
                    row: original,
                    units: const <String>[],
                    onSave: (ActivityEditDraft draft) async {
                      saved = draft;
                    },
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('activity-register-scope')),
      '120',
    );
    await tester.enterText(
      find.byKey(const Key('activity-register-reason')),
      'Revised at site',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pump();
    await tester.pump();

    expect(saved, isNotNull);
    expect(saved!.toJson(), <String, dynamic>{
      'unit': '%',
      'scope': 120,
      'expectedStart': '2026-07-26',
      'expectedFinish': '2026-11-22',
      'reason': 'Revised at site',
      'confirmUnitChange': false,
    });
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('scope sheet blocks save when the reason is empty', (
    WidgetTester tester,
  ) async {
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () {
                  showActivityRegisterCellEditSheet(
                    context,
                    row: _row(),
                    units: const <String>[],
                    onSave: (_) async {
                      saves += 1;
                    },
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pump();

    expect(find.text('Change reason is required'), findsOneWidget);
    expect(find.text('No changes made'), findsNothing);
    expect(saves, 0);
  });

  testWidgets('unchanged scope and dates keep the dialog open', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () {
                  showActivityRegisterCellEditSheet(
                    context,
                    row: _row(),
                    units: const <String>['%', 'Cum', 'Rmt', 'Tkm'],
                    onSave: (_) async {
                      saves += 1;
                    },
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(
      find.text('Edit Activity - Modify Scope & Schedule'),
      findsOneWidget,
    );
    expect(find.text('2362.5'), findsOneWidget);
    expect(find.text('26/07/2026'), findsOneWidget);
    expect(find.text('22/11/2026'), findsOneWidget);
    expect(find.textContaining('Task Code:'), findsOneWidget);
    expect(
      find.textContaining('Blanketing (CH 25400 to CH 26000)'),
      findsOneWidget,
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
    expect(find.text('%'), findsWidgets);
    expect(find.text('Rmt'), findsOneWidget);
    expect(find.text('Tkm'), findsOneWidget);
    await tester.tap(find.text('Cum').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('activity-register-reason')),
      'testing',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pump();

    expect(find.text('No changes made'), findsOneWidget);
    expect(
      find.text('Edit Activity - Modify Scope & Schedule'),
      findsOneWidget,
    );
    expect(saves, 0);
  });

  test('save errors keep the backend message', () {
    final RequestOptions options = RequestOptions(
      path: '/api/activity-register/activities/7',
    );
    final DioException error = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 500,
        data: <String, dynamic>{
          'message': 'Scope cannot be less than completed quantity (144)',
        },
      ),
    );
    expect(
      activityRegisterDialogMessage(error),
      'Scope cannot be less than completed quantity (144)',
    );

    final DioException expired = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 401,
        data: <String, dynamic>{'message': 'nope'},
      ),
    );
    expect(
      activityRegisterDialogMessage(expired),
      'Session expired. Please sign in again.',
    );
  });
}

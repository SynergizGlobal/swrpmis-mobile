import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/providers/activity_register_provider.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_table.dart';

class _FixedController extends ActivityRegisterController {
  _FixedController(this._state);

  final ActivityRegisterState _state;

  @override
  ActivityRegisterState build() => _state;
}

void main() {
  Future<void> pumpState(
    WidgetTester tester,
    ActivityRegisterState state,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          activityRegisterControllerProvider.overrideWith(
            () => _FixedController(state),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ActivityRegisterPage(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> expandFilters(WidgetTester tester) async {
    await tester.tap(find.text('Filters'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('initial loading shows fullscreen loader only', (
    WidgetTester tester,
  ) async {
    await pumpState(tester, ActivityRegisterState.initial());
    expect(find.text('Activity Register'), findsOneWidget);
    expect(find.byType(AppFullscreenLoader), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(ActivityRegisterTable), findsNothing);
    expect(find.text('Filters'), findsNothing);
    expect(find.text('Search activities'), findsNothing);
  });

  testWidgets('canView false shows no access', (WidgetTester tester) async {
    await pumpState(
      tester,
      const ActivityRegisterState(
        query: ActivityRegisterListQuery(),
        snapshot: ActivityRegisterSnapshot(
          permissions: ActivityRegisterPermissions.none,
        ),
        loading: false,
        loadingFilters: false,
        error: null,
        bootstrapped: true,
      ),
    );
    expect(find.text('No access'), findsOneWidget);
  });

  testWidgets('bootstrapped ready shows filters and load prompt', (
    WidgetTester tester,
  ) async {
    await pumpState(
      tester,
      ActivityRegisterState(
        query: const ActivityRegisterListQuery(),
        snapshot: ActivityRegisterSnapshot(
          permissions: const ActivityRegisterPermissions(
            canView: true,
            canEdit: true,
            canDelete: true,
            canClearActuals: true,
          ),
          contracts: const <ActivityRegisterContract>[
            ActivityRegisterContract(
              contractId: 'C1',
              contractShortName: 'Contract One',
              projectId: 'P1',
              projectName: 'Project One',
            ),
          ],
        ),
        loading: false,
        loadingFilters: false,
        error: null,
        bootstrapped: true,
      ),
    );
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Search activities'), findsOneWidget);
    expect(find.byType(ActivityRegisterTable), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(AppFullscreenLoader), findsNothing);
    await expandFilters(tester);
    expect(find.text('Project *'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
  });

  testWidgets('first search keeps filters and hides the table', (
    WidgetTester tester,
  ) async {
    await pumpState(
      tester,
      ActivityRegisterState(
        query: const ActivityRegisterListQuery(
          projectId: 'P1',
          contractId: 'C1',
        ),
        snapshot: ActivityRegisterSnapshot(
          permissions: const ActivityRegisterPermissions(
            canView: true,
            canEdit: false,
            canDelete: false,
            canClearActuals: false,
          ),
          contracts: const <ActivityRegisterContract>[
            ActivityRegisterContract(
              contractId: 'C1',
              contractShortName: 'Contract One',
              projectId: 'P1',
              projectName: 'Project One',
            ),
          ],
        ),
        loading: true,
        loadingFilters: false,
        error: null,
        bootstrapped: true,
      ),
    );
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byType(AppFullscreenLoader), findsOneWidget);
    expect(find.byType(ActivityRegisterTable), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Search activities'), findsNothing);
  });

  testWidgets('search in flight keeps the current table under the loader', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpState(
      tester,
      ActivityRegisterState(
        query: const ActivityRegisterListQuery(
          projectId: 'P1',
          contractId: 'C1',
        ),
        snapshot: ActivityRegisterSnapshot(
          permissions: const ActivityRegisterPermissions(
            canView: true,
            canEdit: false,
            canDelete: false,
            canClearActuals: false,
          ),
          contracts: const <ActivityRegisterContract>[
            ActivityRegisterContract(
              contractId: 'C1',
              contractShortName: 'Contract One',
              projectId: 'P1',
              projectName: 'Project One',
            ),
          ],
          activities: const <ActivityRow>[
            ActivityRow(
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
            ),
          ],
          loaded: true,
        ),
        loading: true,
        loadingFilters: false,
        error: null,
        bootstrapped: true,
      ),
    );
    expect(find.byType(ActivityRegisterTable), findsOneWidget);
    expect(find.text('BLKT_S1_BLKT_SS1'), findsOneWidget);
    expect(find.byType(AppFullscreenLoader), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}

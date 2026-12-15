import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/providers/activity_register_provider.dart';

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

  testWidgets('initial loading shows filters shell', (
    WidgetTester tester,
  ) async {
    await pumpState(tester, ActivityRegisterState.initial());
    expect(find.text('Activity Register'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Project *'), findsOneWidget);
    expect(find.text('Contract *'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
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
    expect(find.text('Project *'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
  });
}

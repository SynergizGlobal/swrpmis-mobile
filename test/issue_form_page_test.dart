import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config_controller.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/core/notifications/device_token_sync.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/issues/data/datasources/issue_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_form.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/add_issue_form_page.dart';

class _FakeAuthController extends AuthController {
  _FakeAuthController(Ref ref, AuthSession session)
    : super(
        ref,
        ref.read(loginUseCaseProvider),
        ref.read(authLocalDataSourceProvider),
        ref.read(authRemoteDataSourceProvider),
        ref.read(deviceTokenSyncProvider),
      ) {
    state = AsyncData<AuthSession?>(session);
  }
}

class _FakeIssueDataSource extends IssueRemoteDataSource {
  _FakeIssueDataSource({required this.master, this.detail = IssueDetail.empty})
    : super(Dio());

  final IssueFormMaster master;
  final IssueDetail detail;

  String? lastVerifyAction;
  String? lastVerifyRemarks;

  @override
  Future<IssueFormMaster> getAddIssueFormMaster(String issueId) async => master;

  @override
  Future<IssueDetail> getIssueDetail(String issueId) async => detail;

  @override
  Future<List<IssueFormOption>> fetchIssueFormContracts(
    String projectIdFk,
  ) async => const <IssueFormOption>[];

  @override
  Future<List<String>> fetchIssueFormStructureTypes(
    String contractIdFk,
  ) async => const <String>[];

  @override
  Future<List<IssueStructureItem>> fetchIssueFormStructures({
    required String contractIdFk,
    required List<String> structureTypes,
  }) async => const <IssueStructureItem>[];

  @override
  Future<List<IssueComponentItem>> fetchIssueFormComponents({
    required String contractIdFk,
    required List<String> structureIds,
  }) async => const <IssueComponentItem>[];

  @override
  Future<List<IssueFormOption>> fetchIssueFormCategories(
    String contractTypeFk,
  ) async => const <IssueFormOption>[];

  @override
  Future<List<IssueFormOption>> fetchIssueFormTitles(String categoryFk) async =>
      const <IssueFormOption>[];

  @override
  Future<String> verifyIssue({
    required String issueId,
    required String verifyAction,
    required String verificationRemarks,
  }) async {
    lastVerifyAction = verifyAction;
    lastVerifyRemarks = verificationRemarks;
    return verifyAction == 'approve'
        ? 'Issue approved. It is now Raised.'
        : 'Issue rejected. The person who raised it has been notified.';
  }
}

IssueFormMaster _sampleMaster() {
  return const IssueFormMaster(
    projects: <IssueFormOption>[IssueFormOption(id: 'P01', label: 'Project 1')],
    statuses: <IssueFormOption>[
      IssueFormOption(id: 'Raised', label: 'Raised'),
      IssueFormOption(id: 'Assigned', label: 'Assigned'),
      IssueFormOption(id: 'Escalated', label: 'Escalated'),
      IssueFormOption(id: 'Closed', label: 'Closed'),
      IssueFormOption(id: 'To Be Verified', label: 'To Be Verified'),
      IssueFormOption(id: 'Rejected', label: 'Rejected'),
    ],
    priorities: <IssueFormOption>[IssueFormOption(id: 'High', label: 'High')],
    categories: <IssueFormOption>[IssueFormOption(id: 'Civil', label: 'Civil')],
    responsiblePersons: <IssueFormOption>[
      IssueFormOption(id: 'PMIS_DA_009', label: 'Anil - SSE'),
    ],
    escalatedTo: <IssueFormOption>[
      IssueFormOption(id: 'PMIS_SU_002', label: 'Meera - DyCE'),
    ],
    otherOrganizations: <IssueFormOption>[
      IssueFormOption(id: 'SWR', label: 'SWR'),
    ],
    fileTypes: <IssueFormOption>[IssueFormOption(id: 'Photo', label: 'Photo')],
    actionTakens: <IssueActionTaken>[
      IssueActionTaken(
        userName: 'Anil',
        createdDate: '12-08-2026',
        comment: 'Updated: Issue Status, Assigned Date',
      ),
    ],
  );
}

Widget _wrap({
  required Widget child,
  required _FakeIssueDataSource dataSource,
  AuthSession session = const AuthSession(
    userId: 'PMIS_U1',
    userName: 'nihal',
    designation: '',
  ),
}) {
  return ProviderScope(
    overrides: <Override>[
      appConfigProvider.overrideWithValue(
        const AppConfig(appName: 'SWR PMIS', baseUrl: 'https://example.com'),
      ),
      dioProvider.overrideWithValue(Dio()),
      issueRemoteDataSourceProvider.overrideWithValue(dataSource),
      authControllerProvider.overrideWith(
        (Ref ref) => _FakeAuthController(ref, session),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 800)),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Add form prefills Reported by, omits Status/legacy fields, and validates',
    (WidgetTester tester) async {
      final _FakeIssueDataSource ds = _FakeIssueDataSource(
        master: _sampleMaster(),
      );
      await tester.pumpWidget(
        _wrap(child: const AddIssueFormPage(), dataSource: ds),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Issue'), findsOneWidget);
      expect(find.text('Issue Status *'), findsNothing);
      expect(find.text('Department'), findsNothing);
      expect(find.text('Zonal railway'), findsNothing);
      expect(find.text('HOD'), findsNothing);
      expect(find.text('Remarks'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Reported by *'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('nihal -'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();
      expect(find.text('Please select a project.'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Verifier edit shows history, locked status, saved project/contract, and verifies',
    (WidgetTester tester) async {
      final _FakeIssueDataSource ds = _FakeIssueDataSource(
        master: _sampleMaster(),
        detail: const IssueDetail(
          issueId: 'ISS_42',
          projectIdFk: 'P99',
          projectName: 'Saved Unassigned Project',
          contractIdFk: 'C99',
          contractShortName: 'Saved Contract 99',
          categoryFk: 'Civil',
          title: 'Water logging',
          priorityFk: 'High',
          statusFk: 'To Be Verified',
          otherOrganization: 'SWR',
          reportedBy: 'nihal -',
          readonlyForm: true,
          canVerify: true,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          child: const AddIssueFormPage(issueId: 'ISS_42'),
          dataSource: ds,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Issue (ISS_42)'), findsOneWidget);
      expect(
        find.text(
          'Verification pending - review details and Approve or Reject below.',
        ),
        findsOneWidget,
      );
      expect(find.text('Saved Unassigned Project'), findsOneWidget);
      expect(find.text('Saved Contract 99'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Update'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Modified By'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Modified By'), findsOneWidget);
      expect(find.text('Updated: Issue Status, Assigned Date'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('To Be Verified'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('To Be Verified'), findsOneWidget);

      final Finder rejectButton = find.widgetWithText(OutlinedButton, 'Reject');
      await tester.scrollUntilVisible(
        rejectButton,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(rejectButton);
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter verification remarks before rejecting.'),
        findsOneWidget,
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Verification Remarks'),
        'Verified at site',
      );
      final Finder approveButton = find.widgetWithText(FilledButton, 'Approve');
      await tester.scrollUntilVisible(
        approveButton,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(approveButton);
      await tester.pumpAndSettle();
      expect(find.text('Approve Issue'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
      await tester.pumpAndSettle();

      expect(ds.lastVerifyAction, 'approve');
      expect(ds.lastVerifyRemarks, 'Verified at site');
      expect(find.text('Issue approved. It is now Raised.'), findsOneWidget);
    },
  );

  testWidgets(
    'Read-only Escalated view shows view-only banner and conditional fields',
    (WidgetTester tester) async {
      final _FakeIssueDataSource ds = _FakeIssueDataSource(
        master: _sampleMaster(),
        detail: const IssueDetail(
          issueId: 'ISS_77',
          projectIdFk: 'P01',
          contractIdFk: 'C01',
          categoryFk: 'Civil',
          title: 'Slope slip',
          priorityFk: 'High',
          statusFk: 'Escalated',
          otherOrganization: 'SWR',
          reportedBy: 'nihal - SSE',
          assignedDate: '2026-08-10',
          escalationDate: '2026-08-12',
          resolvedDate: '2026-08-15',
          responsiblePersonUserId: 'PMIS_DA_009',
          escalatedToUserId: 'PMIS_SU_002',
          readonlyForm: true,
          canVerify: false,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          child: const AddIssueFormPage(issueId: 'ISS_77'),
          dataSource: ds,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'View only - you do not have permission to update this issue.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Update'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Approve'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Resolved Date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Assigned Date *'), findsOneWidget);
      expect(find.text('Responsible Person (SWR) *'), findsOneWidget);
      expect(find.text('Escalated Date *'), findsOneWidget);
      expect(find.text('Escalated To *'), findsOneWidget);
      expect(find.text('Resolved Date'), findsOneWidget);
    },
  );
}

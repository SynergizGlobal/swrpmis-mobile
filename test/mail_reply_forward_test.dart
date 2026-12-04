import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/mail_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_dashboard.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/pages/mail_compose_page.dart';

class _TrackingMailDs extends MailRemoteDataSource {
  _TrackingMailDs() : super(Dio());

  int projectsCalls = 0;
  final List<String> contractsCalledForProjects = <String>[];
  final List<String> recipientsCalledForContracts = <String>[];

  @override
  Future<String> generateReference() async => '#MAIL-AUTO-999';

  @override
  Future<List<MailComposeProject>> fetchComposeProjects() async {
    projectsCalls += 1;
    return const <MailComposeProject>[
      MailComposeProject(
        projectId: 'P01',
        projectName: 'Hubballi-Ankola New Line',
      ),
      MailComposeProject(
        projectId: 'P03',
        projectName: 'Bagalkot–Kudachi New Railway Line',
      ),
    ];
  }

  @override
  Future<List<MailComposeContract>> fetchComposeContracts(
    String projectId,
  ) async {
    contractsCalledForProjects.add(projectId);
    if (projectId != 'P03') {
      return const <MailComposeContract>[];
    }
    return const <MailComposeContract>[
      MailComposeContract(
        contractId: 'P03CN01',
        contractShortName: 'BGK-KUD New Line: Yadwad–Jamkhandi',
        contractName:
            'Construction of New Broad Gauge Railway Line Track between Yadwad and Jamkhandi',
        projectId: 'P03',
      ),
    ];
  }

  @override
  Future<List<MailRecipient>> fetchRecipientsByContract(
    String contractShortName,
  ) async {
    recipientsCalledForContracts.add(contractShortName);
    return const <MailRecipient>[
      MailRecipient(
        userId: 'PMIS_SU_008',
        username: 'Avinash Thakur',
        emailId: 'avinash@example.com',
      ),
      MailRecipient(
        userId: 'PMIS_RU_001',
        username: 'AJEET KUMAR',
        emailId: 'ajeet@example.com',
      ),
      MailRecipient(
        userId: 'PMIS_DA_002',
        username: 'Yogananda Babu Yagani',
        emailId: 'yogananda@example.com',
      ),
    ];
  }

  @override
  Future<List<MailMessage>> fetchDrafts() async => const <MailMessage>[];
  @override
  Future<List<MailMessage>> fetchInbox() async => const <MailMessage>[];
  @override
  Future<List<MailMessage>> fetchSent() async => const <MailMessage>[];
  @override
  Future<List<MailMessage>> fetchTrash() async => const <MailMessage>[];
  @override
  Future<List<MailMessage>> fetchStarred() async => const <MailMessage>[];
  @override
  Future<List<MailLabel>> fetchLabels() async => const <MailLabel>[];
  @override
  Future<MailDashboardData> fetchDashboard() async => const MailDashboardData(
        summary: MailDashboardSummary(
          totalMail: 0,
          replyRequired: 0,
          replied: 0,
          pendingToReply: 0,
          pendingWithOthers: 0,
          overdueMails: 0,
        ),
        rows: <MailCorrespondenceRow>[],
      );
}

List<MailThreadMessage> _sampleThread() => <MailThreadMessage>[
      MailThreadMessage(
        id: 429,
        mailId: 429,
        threadId: 400,
        parentMessageId: null,
        senderId: 'PMIS_SU_008',
        senderName: 'Avinash Thakur',
        subject: 'Re: Testing 1',
        body: 'Hello',
        action: 'ORIGINAL',
        sentAt: DateTime(2026, 11, 26),
        toUserIds: const <String>['AJEET KUMAR', 'PMIS_ME_999'],
        ccUserIds: const <String>['Yogananda Babu Yagani'],
        bccUserIds: const <String>[],
        attachments: const <MailThreadAttachment>[],
        referenceId: 'P03CN01/KRC/CONHQ/00006',
        category: 'Inspection',
        priority: 'NORMAL',
        requiredResponse: true,
        targetResponseDate: DateTime(2026, 11, 26),
      ),
    ];

void main() {
  test('MailRemoteDataSource uses exact QA methods, multipart, and URL encoding', () async {
    final List<RequestOptions> captured = <RequestOptions>[];
    final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.test/swrpmis_qa'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          captured.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <dynamic>[],
            ),
          );
        },
      ),
    );
    final MailRemoteDataSource ds = MailRemoteDataSource(dio);

    await ds.fetchComposeProjects();
    await ds.fetchComposeContracts('P03');
    await ds.fetchRecipientsByContract('BGK-KUD New Line: Yadwad–Jamkhandi');

    expect(captured, hasLength(3));

    expect(captured[0].method, 'GET');
    expect(captured[0].path, '/contract/ajax/getProjectsFilterListInContract');

    expect(captured[1].method, 'POST');
    expect(captured[1].path, '/contract/ajax/getContracts');
    expect(captured[1].data, isA<FormData>());
    final FormData form = captured[1].data as FormData;
    expect(
      form.fields.any((MapEntry<String, String> e) =>
          e.key == 'project_id_fk' && e.value == 'P03'),
      isTrue,
    );

    expect(captured[2].method, 'GET');
    expect(
      captured[2].path,
      '/api/mail/recipients/by-contract?contractShortName=BGK-KUD%20New%20Line%3A%20Yadwad%E2%80%93Jamkhandi',
    );
  });

  testWidgets('Reply prefills project, contract, To=sender, CC empty, and calls all 3 APIs', (tester) async {
    final _TrackingMailDs ds = _TrackingMailDs();
    final MailComposeInitialData initial = buildMailReplyForwardInitialData(
      mode: MailComposeMode.reply,
      threadMessages: _sampleThread(),
      currentUserId: 'PMIS_ME_999',
    );

    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          mailRemoteDataSourceProvider.overrideWithValue(ds),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: MailComposePage(initialData: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(ds.projectsCalls, greaterThanOrEqualTo(1));
    expect(ds.contractsCalledForProjects, contains('P03'));
    expect(
      ds.recipientsCalledForContracts,
      contains('BGK-KUD New Line: Yadwad–Jamkhandi'),
    );

    final DropdownButton<String> projectDropdown =
        tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>).at(0),
    );
    final DropdownButton<String> contractDropdown =
        tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>).at(1),
    );
    expect(projectDropdown.value, 'P03');
    expect(contractDropdown.value, 'P03CN01');

    expect(find.widgetWithText(InputChip, 'Avinash Thakur'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'AJEET KUMAR'), findsNothing);
    expect(find.widgetWithText(InputChip, 'Yogananda Babu Yagani'), findsNothing);
    expect(find.text('Re: Testing 1'), findsOneWidget);
    expect(find.text('P03CN01/KRC/CONHQ/00006'), findsOneWidget);
  });

  testWidgets('Reply All prefills To=sender+original To and CC=original CC', (tester) async {
    final _TrackingMailDs ds = _TrackingMailDs();
    final MailComposeInitialData initial = buildMailReplyForwardInitialData(
      mode: MailComposeMode.replyAll,
      threadMessages: _sampleThread(),
      currentUserId: 'PMIS_ME_999',
    );

    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          mailRemoteDataSourceProvider.overrideWithValue(ds),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: MailComposePage(initialData: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(ds.contractsCalledForProjects, contains('P03'));
    expect(
      ds.recipientsCalledForContracts,
      contains('BGK-KUD New Line: Yadwad–Jamkhandi'),
    );
    expect(find.widgetWithText(InputChip, 'Avinash Thakur'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'AJEET KUMAR'), findsOneWidget);
    expect(
      find.widgetWithText(InputChip, 'Yogananda Babu Yagani'),
      findsOneWidget,
    );
    expect(find.text('Re: Testing 1'), findsOneWidget);
  });

  testWidgets('Forward prefills project, contract, Fwd subject, and leaves To/CC empty', (tester) async {
    final _TrackingMailDs ds = _TrackingMailDs();
    final MailComposeInitialData initial = buildMailReplyForwardInitialData(
      mode: MailComposeMode.forward,
      threadMessages: _sampleThread(),
      currentUserId: 'PMIS_ME_999',
    );

    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          mailRemoteDataSourceProvider.overrideWithValue(ds),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: MailComposePage(initialData: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(ds.contractsCalledForProjects, contains('P03'));
    expect(
      ds.recipientsCalledForContracts,
      contains('BGK-KUD New Line: Yadwad–Jamkhandi'),
    );
    final DropdownButton<String> projectDropdown =
        tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>).at(0),
    );
    final DropdownButton<String> contractDropdown =
        tester.widget<DropdownButton<String>>(
      find.byType(DropdownButton<String>).at(1),
    );
    expect(projectDropdown.value, 'P03');
    expect(contractDropdown.value, 'P03CN01');

    expect(find.byType(InputChip), findsNothing);
    expect(find.text('Fwd: Re: Testing 1'), findsOneWidget);
    expect(find.text('P03CN01/KRC/CONHQ/00006'), findsOneWidget);
  });
}

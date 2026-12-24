import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/document_repository.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_parse.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';

void main() {
  test('parseMailDateTime handles array and ISO', () {
    final DateTime? fromArray = parseMailDateTime(<dynamic>[
      2026,
      10,
      14,
      11,
      18,
      35,
      823180000,
    ]);
    expect(fromArray?.year, 2026);
    expect(fromArray?.month, 10);
    expect(fromArray?.day, 14);
    expect(fromArray?.hour, 11);

    final DateTime? fromIso = parseMailDateTime('2026-10-20T15:06:04.415297');
    expect(fromIso?.year, 2026);
    expect(fromIso?.month, 10);
    expect(fromIso?.day, 20);
  });

  test('parseMailDateTime date-only array', () {
    final DateTime? date = parseMailDateTime(<dynamic>[2026, 10, 23]);
    expect(date?.year, 2026);
    expect(date?.month, 10);
    expect(date?.day, 23);
    expect(date?.hour, 0);
  });

  test('inbox draft sent parsers', () {
    final List<MailMessage> inbox = parseMailInboxList(<dynamic>[
      <String, dynamic>{
        'id': 571,
        'mailId': 326,
        'emailId': 'aman.thakur@synergizglobal.com',
        'read': false,
        'subject': 'test correspondence letterno',
        'body': 'lettter testing',
        'senderEmail': 'aman.thakur@synergizglobal.com',
        'createdAt': <dynamic>[2026, 10, 14, 11, 18, 35, 823180000],
        'referenceId': '#MAIL-2026-00265',
        'category': 'Inspection',
        'priority': 'NORMAL',
        'tags': <String>['FollowUp'],
      },
    ]);
    expect(inbox, hasLength(1));
    expect(inbox.single.mailId, 326);
    expect(inbox.single.read, isFalse);
    expect(inbox.single.tags, <String>['FollowUp']);

    final List<MailMessage> drafts = parseMailDraftList(<dynamic>[
      <String, dynamic>{
        'id': 296,
        'subject': 'Review Required',
        'body': 'Testing Mail',
        'draft': true,
        'createdAt': <dynamic>[2026, 10, 6, 15, 47, 9, 168723000],
        'referenceId': '#MAIL-2026-00240',
        'category': 'Inspection',
        'requiredResponse': true,
        'targetResponseDate': <dynamic>[2026, 10, 15],
        'priority': 'NORMAL',
      },
    ]);
    expect(drafts.single.draft, isTrue);
    expect(drafts.single.mailId, 296);
    expect(drafts.single.targetResponseDate?.day, 15);

    // Compose save sends toUserIds/ccUserIds/bccUserIds; drafts list must
    // bind those keys (not only legacy to/cc/bcc) when reopening a draft.
    final List<MailMessage> draftWithUserIds = parseMailDraftList(<dynamic>[
      <String, dynamic>{
        'id': 412,
        'subject': 'Testing the Draft System In the Mobile',
        'body': '',
        'draft': true,
        'category': 'Inspection',
        'requiredResponse': true,
        'projectId': 'P03',
        'contractId': 'P03CN01',
        'toUserIds': <String>['PMIS_RU_001', 'PMIS_SU_008'],
        'ccUserIds': <String>['PMIS_ME_999'],
        'bccUserIds': <dynamic>[
          <String, dynamic>{'userId': 'PMIS_IT_001', 'username': 'IT User'},
        ],
      },
    ]);
    expect(draftWithUserIds.single.to, <String>['PMIS_RU_001', 'PMIS_SU_008']);
    expect(draftWithUserIds.single.cc, <String>['PMIS_ME_999']);
    expect(draftWithUserIds.single.bcc, <String>['PMIS_IT_001']);

    final List<MailMessage> sent = parseMailSentList(<dynamic>[
      <String, dynamic>{
        'id': 328,
        'subject': 'RDSO Drawing',
        'body': 'testing message',
        'status': 'SENT',
        'createdAt': '2026-10-20T15:06:04.415297',
        'sentAt': '2026-10-20T15:06:04.415302',
        'to': <String>['saltaf.h@synergizglobal.com'],
        'attachment': false,
      },
    ]);
    expect(sent.single.status, 'SENT');
    expect(sent.single.to, <String>['saltaf.h@synergizglobal.com']);
    expect(sent.single.sentAt, isNotNull);
  });

  test('labels parse', () {
    final List<MailLabel> labels = parseMailLabels(<dynamic>[
      <String, dynamic>{'id': 1, 'name': 'development', 'color': '#2563EB'},
    ]);
    expect(labels.single.name, 'development');
    expect(labels.single.colorHex, '#2563EB');
  });

  test('compose projects/contracts/recipients/draft id parse', () {
    final projects = parseMailComposeProjects(<dynamic>[
      <String, dynamic>{
        'project_id_fk': 'P03',
        'project_name': 'Bagalkot—Kudachi New Railway Line',
      },
    ]);
    expect(projects.single.projectId, 'P03');

    final contracts = parseMailComposeContracts(<String, dynamic>{
      'aaData': <dynamic>[
        <String, dynamic>{
          'contract_id': 'P03CN01',
          'contract_short_name': 'BGK-KUD New Line: Yadwad–Jamkhandi',
          'contract_name': 'Construction',
        },
      ],
    });
    expect(contracts.single.contractId, 'P03CN01');
    expect(contracts.single.contractShortName, contains('BGK-KUD'));

    final recipients = parseMailRecipients(<dynamic>[
      <String, dynamic>{'user_id': 'PMIS_RU_001', 'user_name': 'User One'},
    ]);
    expect(recipients.single.userId, 'PMIS_RU_001');
    expect(recipients.single.username, 'User One');

    expect(parseMailDraftId(<String, dynamic>{'id': 77}), 77);
    expect(
      parseMailDraftId(<String, dynamic>{
        'data': <String, dynamic>{'mailId': 88},
      }),
      88,
    );
  });

  test('parseMailInboxList maps QA attachment objects with ids', () {
    final List<MailMessage> inbox = parseMailInboxList(<dynamic>[
      <String, dynamic>{
        'id': 571,
        'mailId': 429,
        'subject': 'Re: Testing 1',
        'body': 'See attached',
        'senderEmail': 'user@example.com',
        'createdAt': <dynamic>[2026, 11, 26, 14, 45, 14, 261561000],
        'attachments': <dynamic>[
          <String, dynamic>{
            'id': 421,
            'mailId': null,
            'attachmentType': 'LOCAL',
            'fileName': 'RFI_QA_MNB_25475_EXCLVL_PCC_LVL_0001_Details_Pdf.pdf',
            'fileType': 'application/pdf',
            'fileExtension': 'pdf',
            'fileSize': 696588,
            'repositoryDocuments': null,
            'linkedDocuments': null,
          },
        ],
      },
    ]);
    expect(inbox.single.hasAttachments, isTrue);
    expect(
      inbox.single.attachments.single.name,
      'RFI_QA_MNB_25475_EXCLVL_PCC_LVL_0001_Details_Pdf.pdf',
    );
    expect(inbox.single.attachments.single.id, 421);
  });

  test('applyListMessageAttachmentsToThread fills thread from inbox row', () {
    final MailMessage inboxItem = parseMailInboxList(<dynamic>[
      <String, dynamic>{
        'id': 571,
        'mailId': 429,
        'subject': 'Re: Testing 1',
        'body': 'See attached',
        'senderEmail': 'user@example.com',
        'attachments': <dynamic>[
          <String, dynamic>{
            'id': 421,
            'fileName': 'RFI_QA_MNB_25475_EXCLVL_PCC_LVL_0001_Details_Pdf.pdf',
          },
        ],
      },
    ]).single;

    final List<MailThreadMessage> merged = applyListMessageAttachmentsToThread(
      <MailThreadMessage>[
        MailThreadMessage(
          id: 429,
          mailId: 429,
          threadId: 400,
          parentMessageId: null,
          senderId: 'PMIS_SU_008',
          senderName: 'Tester',
          subject: 'Re: Testing 1',
          body: 'See attached',
          action: 'REPLY',
          sentAt: null,
          toUserIds: const <String>['PMIS_IT_001'],
          ccUserIds: const <String>[],
          bccUserIds: const <String>[],
          attachments: const <MailThreadAttachment>[],
        ),
      ],
      inboxItem,
    );

    expect(merged.single.attachments, hasLength(1));
    expect(merged.single.attachments.single.id, 421);
    expect(merged.single.attachments.single.canOpenFromServer, isTrue);
  });

  test('parseMailThread maps QA attachment fileName on thread messages', () {
    final List<MailThreadMessage> thread = parseMailThread(<String, dynamic>{
      'data': <dynamic>[
        <String, dynamic>{
          'id': 429,
          'mailId': 429,
          'threadId': 400,
          'senderId': 'PMIS_SU_008',
          'senderName': 'Tester',
          'subject': 'Re: Testing 1',
          'body': 'See attached',
          'action': 'REPLY',
          'attachments': <dynamic>[
            <String, dynamic>{
              'id': 421,
              'fileName':
                  'RFI_QA_MNB_25475_EXCLVL_PCC_LVL_0001_Details_Pdf.pdf',
              'fileType': 'application/pdf',
            },
          ],
        },
      ],
    });

    expect(thread.single.attachments.single.name, contains('RFI_QA_MNB'));
    expect(thread.single.attachments.single.id, 421);
  });

  test('parseMailDetail + draft compose prefill from GET /api/mail/449', () {
    final Map<String, dynamic> payload = <String, dynamic>{
      'id': 449,
      'subject': 'dev test mail',
      'body': 'test 123',
      'status': 'DRAFT',
      'draft': true,
      'referenceId': 'P01EL02/CONHQ/CONSO/00001',
      'category': 'Inspection',
      'requiredResponse': false,
      'targetResponseDate': null,
      'priority': 'NORMAL',
      'toUserIds': <String>['PMIS_DA_005'],
      'toUserNames': <String>['Rajat Thenuia'],
      'ccUserIds': <String>['PMIS_DA_003'],
      'ccUserNames': <String>['CMK Gooten'],
      'bccUserIds': <dynamic>[],
      'bccUserNames': <dynamic>[],
      'tags': <dynamic>[],
      'attachments': <dynamic>[],
      'repositoryDocuments': <dynamic>[],
      'linkedDocuments': <dynamic>[],
      'contractShortName': 'dummy',
      'senderName': 'Nihal',
      'correspondenceLetterNo': '',
      'contractId': 'P01EL02',
      'projectId': 'P01',
    };

    final MailThreadMessage? detail = parseMailDetail(payload);
    expect(detail, isNotNull);
    expect(detail!.mailId, 449);
    expect(detail.subject, 'dev test mail');
    expect(detail.body, 'test 123');
    expect(detail.referenceId, 'P01EL02/CONHQ/CONSO/00001');
    expect(detail.category, 'Inspection');
    expect(detail.requiredResponse, isFalse);
    expect(detail.targetResponseDate, isNull);
    expect(detail.priority, 'NORMAL');
    expect(detail.toUserIds, <String>['PMIS_DA_005']);
    expect(detail.toUserNames, <String>['Rajat Thenuia']);
    expect(detail.ccUserIds, <String>['PMIS_DA_003']);
    expect(detail.ccUserNames, <String>['CMK Gooten']);
    expect(detail.bccUserIds, isEmpty);
    expect(detail.projectId, 'P01');
    expect(detail.contractId, 'P01EL02');
    expect(detail.contractShortName, 'dummy');
    expect(detail.correspondenceLetterNo, isEmpty);
    expect(detail.tags, isEmpty);
    expect(detail.attachments, isEmpty);

    final MailComposeInitialData initial = buildMailDraftComposeInitialData(
      detail,
    );
    expect(initial.mode, MailComposeMode.compose);
    expect(initial.projectId, 'P01');
    expect(initial.contractId, 'P01EL02');
    expect(initial.contractShortName, 'dummy');
    expect(initial.toUserIds, <String>['PMIS_DA_005']);
    expect(initial.ccUserIds, <String>['PMIS_DA_003']);
    expect(initial.bccUserIds, isEmpty);
    expect(initial.subject, 'dev test mail');
    expect(initial.body, 'test 123');
    expect(initial.referenceId, 'P01EL02/CONHQ/CONSO/00001');
    expect(initial.category, 'Inspection');
    expect(initial.requiredResponse, isFalse);
    expect(initial.priority, 'NORMAL');
    expect(initial.tags, isEmpty);

    final Map<String, String> knownNames = <String, String>{
      for (final MailRecipient r in initial.knownRecipients)
        r.userId: r.username,
    };
    expect(knownNames['PMIS_DA_005'], 'Rajat Thenuia');
    expect(knownNames['PMIS_DA_003'], 'CMK Gooten');
  });

  test(
    'parseMailDetail keeps LOCAL attachments and recipient names from GET /api/mail/446',
    () {
      final Map<String, dynamic> payload = <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'id': 446,
          'mailId': 446,
          'threadId': 446,
          'senderId': 'PMIS_IT_001',
          'senderName': 'Nihal',
          'subject': 'Testing the mail in mobile',
          'body': 'Testing the mail in mobile',
          'action': 'ORIGINAL',
          'status': 'SENT',
          'category': 'Inspection',
          'priority': 'HIGH',
          'requiredResponse': true,
          'targetResponseDate': <dynamic>[2026, 12, 7],
          'referenceId': null,
          'correspondenceLetterNo': null,
          'toUserIds': <String>['PMIS_IU_002', 'PMIS_RU_001'],
          'toUserNames': <String>['Inspection User', 'Review User'],
          'ccUserIds': <String>['PMIS_SU_008'],
          'ccUserNames': <String>['Site User'],
          'repositoryDocuments': <dynamic>[],
          'linkedDocuments': <dynamic>[],
          'attachments': <dynamic>[
            <String, dynamic>{
              'id': 434,
              'mailId': 446,
              'attachmentType': 'LOCAL',
              'fileName': 'signed_engineer_1.pdf',
              'fileType': 'application/pdf',
              'filePath': '/mail/attachments/signed_engineer_1.pdf',
              'storageFileName': 'signed_engineer_1.pdf',
              'repositoryDocuments': null,
              'linkedDocuments': null,
            },
            <String, dynamic>{
              'id': 435,
              'attachmentType': 'LOCAL',
              'fileName': 'signed_engineer_2.pdf',
              'fileType': 'application/pdf',
              'storageFileName': 'signed_engineer_2.pdf',
            },
            <String, dynamic>{
              'id': 436,
              'attachmentType': 'LOCAL',
              'fileName': 'signed_engineer_3.pdf',
              'fileType': 'application/pdf',
              'filePath': '/mail/attachments/signed_engineer_3.pdf',
            },
          ],
        },
      };

      final MailThreadMessage? detail = parseMailDetail(payload);
      expect(detail, isNotNull);
      expect(detail!.attachments, hasLength(3));
      expect(
        detail.attachments.map((MailThreadAttachment a) => a.id).toList(),
        <int>[434, 435, 436],
      );
      expect(
        detail.attachments.map((MailThreadAttachment a) => a.name).toList(),
        <String>[
          'signed_engineer_1.pdf',
          'signed_engineer_2.pdf',
          'signed_engineer_3.pdf',
        ],
      );
      expect(
        detail.attachments.every(
          (MailThreadAttachment a) => a.canOpenFromServer,
        ),
        isTrue,
      );
      expect(detail.toUserNames, <String>['Inspection User', 'Review User']);
      expect(detail.ccUserNames, <String>['Site User']);
      expect(detail.toDisplayLabels, <String>[
        'Inspection User (PMIS_IU_002)',
        'Review User (PMIS_RU_001)',
      ]);
      expect(detail.ccDisplayLabels, <String>['Site User (PMIS_SU_008)']);
      expect(detail.displaySender, 'Nihal (PMIS_IT_001)');

      final List<MailThreadMessage> threadWithoutAttachments = parseMailThread(
        <String, dynamic>{
          'data': <dynamic>[
            <String, dynamic>{
              'id': 446,
              'mailId': 446,
              'threadId': 446,
              'senderId': 'PMIS_IT_001',
              'senderName': 'Nihal',
              'subject': 'Testing the mail in mobile',
              'body': 'Testing the mail in mobile',
              'action': 'ORIGINAL',
              'toUserIds': <String>['PMIS_IU_002', 'PMIS_RU_001'],
              'ccUserIds': <String>['PMIS_SU_008'],
              'attachments': <dynamic>[],
            },
          ],
        },
      );
      final List<MailThreadMessage> merged = mergeMailDetailIntoThread(
        threadWithoutAttachments,
        detail,
      );
      expect(merged.single.attachments, hasLength(3));
      expect(merged.single.attachments.first.name, 'signed_engineer_1.pdf');
      expect(merged.single.toDisplayLabels.first, contains('Inspection User'));
    },
  );

  test('parseMailThread maps action badges and recipients', () {
    final List<MailThreadMessage> thread = parseMailThread(<String, dynamic>{
      'success': true,
      'data': <dynamic>[
        <String, dynamic>{
          'id': 420,
          'mailId': 420,
          'threadId': 420,
          'parentMessageId': null,
          'senderId': 'PMIS_IT_001',
          'senderName': 'Nihal',
          'subject': 'Testing the draft system',
          'body': 'Testing the draft system in QA',
          'action': 'ORIGINAL',
          'sentAt': <dynamic>[2026, 11, 25, 14, 56, 50, 581913000],
          'toUserIds': <String>['PMIS_RU_001', 'PMIS_SU_008'],
          'ccUserIds': <String>['PMIS_DA_002'],
          'bccUserIds': <dynamic>[],
          'attachments': <dynamic>[],
        },
        <String, dynamic>{
          'id': 421,
          'mailId': 421,
          'threadId': 420,
          'senderId': 'PMIS_SU_008',
          'senderName': 'AJEET KUMAR',
          'subject': 'Re: Testing the draft system',
          'body': 'Testing the Replay Button',
          'action': 'REPLY',
          'sentAt': <dynamic>[2026, 11, 25, 15, 0, 10, 0],
          'toUserIds': <String>['PMIS_IT_001'],
          'ccUserIds': <dynamic>[],
          'attachments': <dynamic>[
            <String, dynamic>{'id': 512, 'name': 'Blanketing_72 (1).pdf'},
          ],
        },
      ],
      'message': 'Thread messages retrieved successfully',
    });

    expect(thread, hasLength(2));
    expect(thread.first.action, 'ORIGINAL');
    expect(thread.first.displaySender, 'Nihal (PMIS_IT_001)');
    expect(thread.first.toUserIds, <String>['PMIS_RU_001', 'PMIS_SU_008']);
    expect(thread.last.action, 'REPLY');
    expect(thread.last.attachments.single.name, 'Blanketing_72 (1).pdf');
    expect(thread.last.attachments.single.id, 512);
    expect(thread.last.attachments.single.canOpenFromServer, isTrue);
    expect(
      formatMailThreadTimestamp(thread.first.sentAt),
      contains('25/11/2026'),
    );
  });

  test('parses verbose null-heavy QA project/contract/recipient arrays', () {
    final List<MailComposeProject> projects = parseMailComposeProjects(
      <dynamic>[
        <String, dynamic>{
          'project_id_fk': 'P01',
          'project_name': 'Hubballi-Ankola New Line',
          'contract_id': null,
          'hod_user_id_fk': null,
          'extra': 'null',
        },
        <String, dynamic>{
          'project_id_fk': 'P03',
          'project_name': 'Bagalkot–Kudachi New Railway Line',
          'contract_id': null,
        },
        <String, dynamic>{
          'project_id_fk': 'P03',
          'project_name': 'Duplicate P03',
        },
        <String, dynamic>{'project_id_fk': null, 'project_name': null},
      ],
    );
    expect(projects, hasLength(2));
    expect(projects.map((MailComposeProject p) => p.projectId), <String>[
      'P01',
      'P03',
    ]);

    final List<MailComposeContract>
    contracts = parseMailComposeContracts(<dynamic>[
      <String, dynamic>{
        'contract_id': 'P03CN01',
        'contract_short_name': 'BGK-KUD New Line: Yadwad–Jamkhandi',
        'contract_name':
            'Construction of New Broad Gauge Railway Line Track between Yadwad and Jamkhandi',
        'project_id_fk': 'P03',
        'project_name': 'Bagalkot–Kudachi New Railway Line',
        'hod_user_id_fk': 'PMIS_RU_001',
        'dy_hod_user_id_fk': 'PMIS_RU_002',
        'contractor_id_fk': 'C001',
        'status': null,
      },
      <String, dynamic>{
        'contract_id': 'P03CN01',
        'contract_short_name': 'Duplicate contract',
      },
    ]);
    expect(contracts, hasLength(1));
    expect(contracts.single.contractId, 'P03CN01');
    expect(contracts.single.projectId, 'P03');

    final List<MailRecipient> recipients = parseMailRecipients(<dynamic>[
      <String, dynamic>{
        'user_id': 'PMIS_SU_008',
        'user_name': 'Avinash Thakur',
        'hod_user_id_fk': null,
        'contract_id': 'P03CN01',
        'contract_short_name': 'BGK-KUD New Line: Yadwad–Jamkhandi',
        'email_id': null,
      },
      <String, dynamic>{
        'user_id': 'PMIS_SU_008',
        'user_name': null,
        'email_id': 'avinash@example.com',
      },
      <String, dynamic>{'user_id': null, 'user_name': null},
    ]);
    expect(recipients, hasLength(1));
    expect(recipients.single.userId, 'PMIS_SU_008');
    expect(recipients.single.username, 'Avinash Thakur');
    expect(recipients.single.emailId, 'avinash@example.com');
  });

  test(
    'resolves project/contract from referenceId and reconciles recipients',
    () {
      const List<MailComposeProject> projects = <MailComposeProject>[
        MailComposeProject(projectId: 'P01', projectName: 'Project One'),
        MailComposeProject(
          projectId: 'P03',
          projectName: 'Bagalkot–Kudachi New Railway Line',
        ),
      ];
      const List<MailComposeContract> contracts = <MailComposeContract>[
        MailComposeContract(
          contractId: 'P03CN01',
          contractShortName: 'BGK-KUD New Line: Yadwad–Jamkhandi',
          contractName: 'Construction of New Broad Gauge Railway Line',
          projectId: 'P03',
        ),
      ];
      const List<MailRecipient> recipients = <MailRecipient>[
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

      expect(
        resolveComposeProjectId(
          projects: projects,
          referenceId: 'P03CN01/KRC/CONHQ/00006',
        ),
        'P03',
      );
      expect(
        resolveComposeContract(
          contracts: contracts,
          referenceId: 'P03CN01/KRC/CONHQ/00006',
        )?.contractId,
        'P03CN01',
      );
      expect(
        reconcileRecipientTokens(
          tokens: const <String>[
            'Avinash Thakur',
            'ajeet@example.com',
            'PMIS_SU_008',
          ],
          recipients: recipients,
        ),
        <String>['PMIS_SU_008', 'PMIS_RU_001'],
      );
    },
  );

  test(
    'buildMailReplyForwardInitialData applies Reply, Reply All, Forward rules',
    () {
      final List<MailThreadMessage> thread = <MailThreadMessage>[
        MailThreadMessage(
          id: 429,
          mailId: 429,
          threadId: 400,
          parentMessageId: null,
          senderId: 'PMIS_SU_008',
          senderName: 'Avinash Thakur',
          subject: 'Re: Testing 1',
          body: 'Original body',
          action: 'ORIGINAL',
          sentAt: DateTime(2026, 11, 26),
          toUserIds: const <String>['PMIS_RU_001', 'PMIS_ME_999'],
          ccUserIds: const <String>['PMIS_DA_002'],
          bccUserIds: const <String>[],
          attachments: const <MailThreadAttachment>[],
          projectId: 'P03',
          contractId: 'P03CN01',
          contractShortName: 'BGK-KUD New Line: Yadwad–Jamkhandi',
          referenceId: 'P03CN01/KRC/CONHQ/00006',
          category: 'Inspection',
          priority: 'NORMAL',
          requiredResponse: true,
          targetResponseDate: DateTime(2026, 11, 26),
        ),
      ];

      final MailComposeInitialData reply = buildMailReplyForwardInitialData(
        mode: MailComposeMode.reply,
        threadMessages: thread,
        currentUserId: 'PMIS_ME_999',
      );
      expect(reply.projectId, 'P03');
      expect(reply.contractId, 'P03CN01');
      expect(reply.contractShortName, 'BGK-KUD New Line: Yadwad–Jamkhandi');
      expect(reply.toUserIds, <String>['PMIS_SU_008']);
      expect(reply.ccUserIds, isEmpty);
      expect(reply.subject, 'Re: Testing 1');
      expect(reply.referenceId, 'P03CN01/KRC/CONHQ/00006');
      expect(reply.parentMailId, 429);
      expect(reply.threadId, 400);

      final MailComposeInitialData replyAll = buildMailReplyForwardInitialData(
        mode: MailComposeMode.replyAll,
        threadMessages: thread,
        currentUserId: 'PMIS_ME_999',
      );
      expect(replyAll.toUserIds, <String>['PMIS_RU_001', 'PMIS_SU_008']);
      expect(replyAll.ccUserIds, <String>['PMIS_DA_002']);
      expect(replyAll.subject, 'Re: Testing 1');

      final MailComposeInitialData forward = buildMailReplyForwardInitialData(
        mode: MailComposeMode.forward,
        threadMessages: thread,
        currentUserId: 'PMIS_ME_999',
      );
      expect(forward.projectId, 'P03');
      expect(forward.contractId, 'P03CN01');
      expect(forward.toUserIds, isEmpty);
      expect(forward.ccUserIds, isEmpty);
      expect(forward.subject, 'Fwd: Re: Testing 1');
    },
  );

  test('parseRepositoryItems reads camelCase and nested data', () {
    final List<RepositoryItem> items = parseRepositoryItems(<dynamic>[
      <String, dynamic>{
        'id': 11,
        'documentName': 'Specs.pdf',
        'fileName': 'Specs.pdf',
        'isFolder': false,
        'fileSize': 2048,
        'parentId': 3,
      },
      <String, dynamic>{
        'data': <String, dynamic>{
          'id': 12,
          'document_name': 'Drawings',
          'is_folder': true,
          'parent_id': null,
        },
      },
    ]);
    expect(items.length, 2);
    expect(items.first.documentName, 'Specs.pdf');
    expect(items.first.isFolder, isFalse);
    expect(items.first.fileSize, 2048);
    expect(items.last.documentName, 'Drawings');
    expect(items.last.isFolder, isTrue);
  });

  test('parseRepositoryMailAttachments maps fileName and mail flags', () {
    final List<RepositoryItem> items = parseRepositoryMailAttachments(<dynamic>[
      <String, dynamic>{
        'id': 77,
        'fileName': 'letter.pdf',
        'fileSize': 100,
        'fileType': 'application/pdf',
        'mailId': 9,
        'referenceId': 'P01EL02/CONHQ/CONSO/00001',
        'createdAt': '2026-12-18T10:00:00',
      },
    ], direction: 'incoming');
    expect(items, hasLength(1));
    expect(items.single.documentName, 'letter.pdf');
    expect(items.single.isMailAttachment, isTrue);
    expect(items.single.isFolder, isFalse);
    expect(items.single.mailDirection, 'incoming');
    expect(items.single.mimeType, 'application/pdf');
    expect(items.single.mailId, 9);
    expect(items.single.referenceId, 'P01EL02/CONHQ/CONSO/00001');
    expect(items.single.mailDate, '2026-12-18');
  });

  test('mailAttachmentDateLabel matches web fe() for array and string', () {
    expect(mailAttachmentDateLabel(null), 'unknown-date');
    expect(mailAttachmentDateLabel(<int>[2026, 12, 7]), '2026-12-07');
    expect(mailAttachmentDateLabel('2026-12-02T08:15:00'), '2026-12-02');
    expect(mailAttachmentDateLabel('not-a-date'), 'unknown-date');
  });

  test('groupRepositoryMailAttachments builds web-style nested folders', () {
    final List<RepositoryItem> files = parseRepositoryMailAttachments(<dynamic>[
      <String, dynamic>{
        'id': 1,
        'fileName': 'a.pdf',
        'fileSize': 10,
        'mailId': 446,
        'createdAt': <int>[2026, 12, 7],
      },
      <String, dynamic>{
        'id': 2,
        'fileName': 'b.pdf',
        'fileSize': 20,
        'mailId': 446,
        'createdAt': <int>[2026, 12, 7],
      },
      <String, dynamic>{
        'id': 3,
        'fileName': 'downloadfile.pdf',
        'fileSize': 54980,
        'mailId': 450,
        'referenceId': 'P01EL02/CONHQ/CONSO/00001',
        'createdAt': '2026-12-18T12:00:00',
      },
      <String, dynamic>{
        'id': 4,
        'fileName': 'orphan.pdf',
        'fileSize': 1,
        // no mailId → skipped from groups
      },
    ], direction: 'outgoing');
    final List<RepositoryItem> folders = groupRepositoryMailAttachments(files);
    expect(folders, hasLength(2));
    expect(folders.every((RepositoryItem i) => i.isFolder), isTrue);
    expect(
      folders.every(
        (RepositoryItem i) => i.virtualKey == RepositoryItem.mailGroupKey,
      ),
      isTrue,
    );
    expect(folders.map((RepositoryItem i) => i.documentName).toSet(), <String>{
      'Mail-446_2026-12-07',
      'P01EL02/CONHQ/CONSO/00001_2026-12-18',
    });

    final List<RepositoryItem> inside = filterRepositoryMailAttachments(
      files,
      mailId: 446,
      mailDate: '2026-12-07',
    );
    expect(inside, hasLength(2));
    expect(inside.every((RepositoryItem i) => i.isFolder), isFalse);
    expect(inside.map((RepositoryItem i) => i.documentName).toList(), <String>[
      'a.pdf',
      'b.pdf',
    ]);

    final List<RepositoryItem> refFolder = filterRepositoryMailAttachments(
      files,
      mailId: 450,
      mailDate: '2026-12-18',
    );
    expect(refFolder, hasLength(1));
    expect(refFolder.single.documentName, 'downloadfile.pdf');
    expect(refFolder.single.fileSize, 54980);
  });

  test('mailDirectionFromName matches Incoming/Outgoing titles', () {
    expect(RepositoryItem.mailDirectionFromName('Incoming'), 'incoming');
    expect(
      RepositoryItem.mailDirectionFromName('Incoming Attachments'),
      'incoming',
    );
    expect(RepositoryItem.mailDirectionFromName('Outgoing'), 'outgoing');
    expect(RepositoryItem.mailDirectionFromName('Reports'), isNull);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_hosts.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_log_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/rfi_log_pdf.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_log_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_log_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_links.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_log_preview_dialog.dart';

class _FakeRfiLogRemoteDataSource extends RfiLogRemoteDataSource {
  _FakeRfiLogRemoteDataSource(this._report) : super(Dio());

  final RfiLogReport _report;

  @override
  Future<RfiLogReport> fetchReport(int id) async => _report;
}

void main() {
  const String selfie =
      r'C:\Users\Vikas\git\swrpmis\Rfi-Storage\uploads\siteImages\5d368f52-edb3-4efa-9533-415d6eb08908_selfie.jpg';
  const String testReport =
      r'C:\Users\Vikas/git/swrpmis/Rfi-Storage/Inspection-Site-Documents/RFI_57_null_report_1790853051049.pdf';

  const Map<String, dynamic> logRow = <String, dynamic>{
    'id': 57,
    'status': 'AE_INSP_ONGOING',
    'contract': 'P01EN01',
    'structure': '43 (RCC Box)',
    'project': 'P01',
    'rfiCategory': 'WORK',
    'rfiDescription': 'Excavation',
    'rfiId': 'RFI_W_RUB_36838_EXCL_EXC_0001',
    'nameOfRepresentative': 'IT Test Contractor Rep',
    'person': null,
    'dateRaised': '01-10-2026',
    'conRespondedDate': '01-10-2026',
    'enggRespondedDate': null,
    'notes': null,
    'txnId': '1790853050301193',
  };

  final Map<String, dynamic> reportJson = <String, dynamic>{
    'reportDetails': <String, dynamic>{
      'rfiStatus': 'Active',
      'rfiId': 'RFI_W_RUB_36838_EXCL_EXC_0001',
      'dateOfCreation': '2026-10-01',
      'project': '4th Line between Itarsi - Bhopal - Bina',
      'contract': 'New Broad gauge line',
      'contractId': 'P01EN01',
      'structureType': 'Important Bridge',
      'structure': '43 (RCC Box)',
      'component': 'Excavation & Levelling',
      'element': 'Excavation',
      'activity': 'Excavation',
      'rfiDescription': 'Excavation',
      'rfiCategory': 'WORK',
      'typeOfRfi': 'Spot RFI',
      'enclosures': 'Excavation',
      'contractor': null,
      'contractorRepresentative': 'IT Test Contractor Rep',
      'clientRepresentative': null,
      'chainage': null,
      'proposedDateOfInspection': '2026-10-01',
      'proposedInspectionTime': '14:30:00',
      'conInspDate': '2026-10-01',
      'conInspTime': '16:40:51',
      'enggInspDate': null,
      'descriptionByContractor': 'Testing... RFI',
      'conLocation': 'Vishwanathapura',
      'clientLocation': 'Vishwanathapura',
      'typeOfTest': 'LAB_TEST',
      'testStatus': 'Accepted',
      'dyHodUserName': 'Mr. A K Meena',
      'validationStatus': null,
      'remarks': null,
      'validationComments': null,
      'selfieContractor': selfie,
      'selfieClient': selfie,
      'testSiteDocumentsContractor': testReport,
      'attachments': <dynamic>[],
    },
    'workDetails': <Map<String, dynamic>>[
      <String, dynamic>{
        'activityName': null,
        'unit': 'Cum',
        'scope': 494.99,
        'completedTillDate': 0,
        'inspectionQuantity': '697.320000',
      },
    ],
    'measurementDetails': <Map<String, dynamic>>[
      <String, dynamic>{
        'component': 'Excavation & Levelling',
        'element': 'Excavation',
        'activityName': 'Excavation',
        'description': '1',
        'measurementType': 'Volume',
        'units': 'km³',
        'l': 3,
        'b': 3,
        'h': 3,
        'weight': null,
        'no': 3,
        'totalQty': 81.0,
      },
    ],
    'checklistItems': <Map<String, dynamic>>[
      for (int index = 0; index < 7; index++)
        <String, dynamic>{
          'enclosureName': 'Excavation',
          'checklistDescription': 'Check $index',
          'conStatus': 'YES',
          'aeStatus': 'YES',
          'contractorRemark': null,
          'aeRemark': '',
        },
    ],
    'enclosures': <dynamic>[],
  };

  test('log row keeps dates, readable status, and a numeric download id', () {
    final RfiLogRow row = RfiLogRow.fromJson(logRow);

    expect(row.id, 57);
    expect(row.rfiId, 'RFI_W_RUB_36838_EXCL_EXC_0001');
    expect(row.dateRaised, '01-10-2026');
    expect(row.conRespondedDate, '01-10-2026');
    expect(row.enggRespondedDate, isEmpty);
    expect(row.person, isEmpty);
    expect(row.notes, isEmpty);
    expect(rfiLogCell(row.person), '—');
    expect(row.status, 'AE_INSP_ONGOING');
    expect(row.statusLabel, 'AE INSP ONGOING');
    expect(rfiLogStatusLabel('INSPECTION_DONE'), 'Approved');
    expect(rfiLogStatusLabel('CANCELLED'), 'Cancelled');
    expect(row.statusLabel, isNot('Open'));
    expect(row.txnId, '1790853050301193');
    expect(
      RfiLogLinks.downloadPath(row.rfiId, row.txnId),
      '/api/rfiLog/pdf/download/RFI_W_RUB_36838_EXCL_EXC_0001/1790853050301193',
    );
  });

  test('report sample keeps schedule, qty 81, and seven checklist rows', () {
    final RfiLogReport report = RfiLogReport.fromJson(reportJson);
    final RfiLogReportDetails details = report.details;

    expect(details.scheduledText, '2026-10-01 14:30:00');
    expect(details.proposedDateOfInspection, '2026-10-01');
    expect(details.proposedInspectionTime, '14:30:00');
    expect(details.conInspDate, '2026-10-01');
    expect(details.conInspTime, '16:40:51');
    expect(details.enggInspDate, isEmpty);
    expect(details.statusText, 'Active');
    expect(report.measurements, hasLength(1));
    expect(report.measurements.single.totalQty, '81');
    expect(report.measurements.single.length, '3');
    expect(report.measurements.single.weight, isEmpty);
    expect(report.measurements.single.component, 'Excavation & Levelling');
    expect(report.measurements.single.description, '1');
    expect(rfiLogPdfText(report.measurements.single.weight), '---');
    expect(report.checklistItems, hasLength(7));
    expect(
      report.checklistGroups.single.titleFor(details.rfiDescription),
      'Excavation / Excavation',
    );
    expect(report.workDetails.single.activityName, isEmpty);
    expect(rfiLogPdfText(report.workDetails.single.activityName), '---');
    expect(report.hasEnclosures, isFalse);
  });

  test('log report builds earthwork location line with chainage and layer', () {
    final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
      'reportDetails': <String, dynamic>{
        'rfiId': 'RFI_W_EW_S2_EFIL_SS10_0552',
        'structureType': 'Earthwork',
        'structure': 'CH 34000 to CH 55800',
        'component': 'Earthwork Filling',
        'element': 'CH 39000 to CH 40000',
        'rfiDescription': 'Formation - Embankment',
        'rfiCategory': 'WORK',
        'chainageFrom': '39740',
        'chainageTo': '39920',
        'layer': 'Layer 3',
        'engineerAuthority': 'AE Test',
        'fddTestPitNos': 'TP-1',
        'fieldCompactionPercentage': 33,
        'manpowerDeployment': '12',
        'mpDeploymentDetails': 'Dozer + roller',
      },
    });
    final RfiLogReportDetails details = report.details;
    expect(details.chainageFrom, '39740');
    expect(details.chainageTo, '39920');
    expect(details.layer, 'Layer 3');
    expect(details.engineerAuthority, 'AE Test');
    expect(details.earthworkDetailPairs, <(String, String)>[
      ('FDD Test Pit Nos', 'TP-1'),
      ('Field Compaction (%)', '33'),
      ('Manpower Deployment', '12'),
      ('M&P Deployment Details', 'Dozer + roller'),
    ]);
    expect(
      details.workLocationDetailsLine,
      'Earthwork/CH 34000 to CH 55800/Earthwork Filling/CH 39000 to CH 40000/39740/39920/3/Formation - Embankment',
    );
  });

  test('log row prefers REOPENED when isRfiReOpened is true', () {
    final RfiLogRow row = RfiLogRow.fromJson(<String, dynamic>{
      ...logRow,
      'status': 'INSPECTION_DONE',
      'isRfiReOpened': true,
    });
    expect(row.isRfiReOpened, isTrue);
    expect(row.statusLabel, 'REOPENED');
  });

  test('log report keeps all multi-element measurements with description', () {
    final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
      'reportDetails': <String, dynamic>{
        'rfiId': 'RFI_W_RUB_36838_FOUN_OPNF_RNFSHT_0001',
        'component': 'Excavation & Levelling, Foundation, Return Wall',
        'element': 'Open Foundation, PCC Work, Return Wall 1',
        'activity': 'Reinforcement & Shuttering, Concreting, Foundation',
        'rfiDescription': 'Reinforcement, Formwork, Concreting',
        'descriptionByContractor': 'dev testing',
        'rfiCategory': 'WORK',
      },
      'measurementDetails': <Map<String, dynamic>>[
        <String, dynamic>{
          'component': 'Foundation',
          'element': 'Open Foundation',
          'activityName': 'Reinforcement & Shuttering',
          'description': '1',
          'measurementType': 'Area',
          'units': 'cm²',
          'l': 1,
          'b': 2,
          'no': 1,
          'totalQty': 2,
        },
        <String, dynamic>{
          'component': 'Foundation',
          'element': 'Open Foundation',
          'activityName': 'Concreting',
          'description': 'aa',
          'measurementType': 'Length',
          'units': 'mm',
          'l': 22,
          'no': 2,
          'totalQty': 44,
        },
        <String, dynamic>{
          'component': 'Return Wall',
          'element': 'Return Wall 1',
          'activityName': 'Foundation',
          'description': '--',
          'measurementType': 'Number',
          'units': 'Nos',
          'no': 22,
          'totalQty': 22,
        },
      ],
    });

    expect(report.details.component, contains('Return Wall'));
    expect(report.details.element, contains('PCC Work'));
    expect(report.details.activity, contains('Concreting'));
    expect(report.measurements, hasLength(3));
    expect(
      report.measurements.map((RfiLogMeasurement m) => m.description).toList(),
      <String>['1', 'aa', '--'],
    );
    expect(report.measurements[0].activityName, 'Reinforcement & Shuttering');
    expect(report.measurements[1].totalQty, '44');
    expect(report.measurements[2].component, 'Return Wall');
    expect(rfiLogPdfText(report.measurements[0].height), '---');
  });

  test('a Windows selfie path is not treated as a URL', () {
    final RfiLogReport report = RfiLogReport.fromJson(reportJson);

    expect(RfiStoredFile.isWindowsPath(selfie), isTrue);
    expect(RfiStoredFile.isHttpUrl(selfie), isFalse);
    expect(report.details.selfieClientIsUrl, isFalse);
    expect(report.details.selfieContractorIsUrl, isFalse);
    expect(RfiStoredFile.isWindowsPath(testReport), isTrue);
    expect(
      RfiStoredFile.fileName(testReport),
      'RFI_57_null_report_1790853051049.pdf',
    );
    expect(RfiStoredFile.isHttpUrl('https://example.com/a.jpg'), isTrue);
    expect(
      RfiStoredFile.looksLikeVideoPath(
        r'C:\git\swrpmis\Rfi-Storage\uploads\siteImages\uuid_clip.mp4',
      ),
      isTrue,
    );
    expect(RfiStoredFile.looksLikeVideoPath('site.jpg'), isFalse);
  });

  test('logo url uses the app base url and empty filters stay null', () {
    expect(
      RfiLogLinks.logoUrl(ApiHosts.qaBaseUrl),
      'https://pmis-swrindianrailways.org/swrpmis_qa/static/media/swrlogo.ed293643301635609477.png',
    );
    final Map<String, dynamic> body = const RfiInspectionFilter(
      structureId: 43,
    ).toJson();
    expect(body['structureId'], 43);
    expect(body['structureId'], isA<int>());
    expect(body['rfiCategory'], isNull);
    expect(body['projectId'], isNull);
    expect(body['itemId'], isNull);
    final Map<String, dynamic> decoded =
        jsonDecode(jsonEncode(body)) as Map<String, dynamic>;
    expect(decoded['structureId'], 43);
  });

  test('pdf bytes start with the pdf header without a logo', () async {
    final RfiLogReport report = RfiLogReport.fromJson(reportJson);
    final bytes = await RfiLogPdf.build(
      report: report,
      fonts: RfiLogPdfFonts.helvetica(),
    );

    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(RfiLogPdf.sections(), hasLength(6));
  });

  test(
    'a logo that is not a real image is skipped and print still builds',
    () async {
      final RfiLogReport report = RfiLogReport.fromJson(reportJson);
      final Uint8List fakePng = Uint8List.fromList(<int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        1,
        2,
        3,
      ]);

      final Uint8List bytes = await RfiLogPdf.build(
        report: report,
        fonts: RfiLogPdfFonts.helvetica(),
        logoBytes: fakePng,
      );

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    },
  );

  test(
    'log report parses validation history, cleared actuals fields, and REJECTED status',
    () async {
      final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
        'reportDetails': <String, dynamic>{
          ...(reportJson['reportDetails'] as Map<String, dynamic>),
          'rfiStatus': 'REJECTED',
          'clearActualsRejectedUserName': 'Nihal',
          'clearActualsRejectedReason': 'testing partial rfi radio button',
        },
        'validationList': <Map<String, dynamic>>[
          <String, dynamic>{
            'validationType': 'SSE',
            'senderName': 'DHARMENDRA KUMAR',
            'validatorName': 'Abhay Singh',
            'sentOn': '02-12-2026 09:36:04',
            'validatedOn': '02-12-2026 09:38:08',
            'remarks': 'NOR',
            'comment': 'Upload some sup docs..',
            'status': 'Returned_For_Clarification',
          },
          <String, dynamic>{
            'validationType': 'DY_CE',
            'senderName': null,
            'validatorName': 'Nihal',
            'sentOn': '',
            'validatedOn': '03-12-2026 17:17:59',
            'remarks': 'NONO',
            'comment': 'Approved',
            'status': 'APPROVED',
          },
        ],
      });

      expect(report.details.statusText, 'Rejected (Actuals Cleared)');
      expect(report.details.clearActualsRejectedUserName, 'Nihal');
      expect(
        report.details.clearActualsRejectedReason,
        'testing partial rfi radio button',
      );
      expect(report.validationList, hasLength(2));
      expect(report.validationList.first.senderName, 'DHARMENDRA KUMAR');
      expect(report.validationList.first.sentOn, '02-12-2026 09:36:04');
      expect(
        report.validationList.first.toTableCells(0, format: rfiLogPdfText),
        <String>[
          '1',
          'SSE',
          'DHARMENDRA KUMAR',
          'Abhay Singh',
          '02-12-2026 09:36:04',
          '02-12-2026 09:38:08',
          'NOR',
          'Upload some sup docs..',
          '---',
          '---',
          'Returned For Clarification',
        ],
      );
      expect(
        report.validationList.last.toTableCells(1, format: rfiLogPdfText),
        <String>[
          '2',
          'DY_CE',
          '---',
          'Nihal',
          '---',
          '03-12-2026 17:17:59',
          'NONO',
          'Approved',
          '---',
          '---',
          'APPROVED',
        ],
      );

      // Reopened still takes precedence over REJECTED.
      final RfiLogReport reopened = RfiLogReport.fromJson(<String, dynamic>{
        'reportDetails': <String, dynamic>{
          'rfiStatus': 'REJECTED',
          'isRfiReOpened': true,
        },
      });
      expect(reopened.details.statusText, 'REOPENED');

      // PDF builds cleanly even when only one cleared-actuals field is present.
      final RfiLogReport singleClearedField = RfiLogReport.fromJson(
        <String, dynamic>{
          'reportDetails': <String, dynamic>{
            ...(reportJson['reportDetails'] as Map<String, dynamic>),
            'rfiStatus': 'REJECTED',
            'clearActualsRejectedUserName': 'Nihal',
          },
          'validationList': <Map<String, dynamic>>[
            <String, dynamic>{
              'validationType': 'SSE',
              'senderName': 'DHARMENDRA KUMAR',
              'validatorName': 'Abhay Singh',
              'sentOn': '02-12-2026 09:36:04',
              'validatedOn': '02-12-2026 09:38:08',
              'remarks': 'NOR',
              'comment': 'okay',
              'status': 'APPROVED',
            },
          ],
        },
      );
      final Uint8List pdfBytes = await RfiLogPdf.build(
        report: singleClearedField,
        fonts: RfiLogPdfFonts.helvetica(),
      );
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
    },
  );

  testWidgets(
    'RfiLogPreviewDialog renders updated status, cleared fields, and 11-column validation table',
    (WidgetTester tester) async {
      final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
        'reportDetails': <String, dynamic>{
          'rfiStatus': 'REJECTED',
          'rfiId': 'RFI_W_MJB_26659_ABTP_A1_RNFSHT_0002',
          'clearActualsRejectedUserName': 'Nihal',
          'clearActualsRejectedReason': 'testing partial rfi radio button',
        },
        'validationList': <Map<String, dynamic>>[
          <String, dynamic>{
            'validationType': 'SSE',
            'senderName': 'DHARMENDRA KUMAR',
            'validatorName': 'Abhay Singh',
            'sentOn': '02-12-2026 09:36:04',
            'validatedOn': '02-12-2026 09:38:08',
            'remarks': 'NOR',
            'comment': 'Upload some sup docs..',
            'status': 'Returned_For_Clarification',
          },
        ],
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            rfiLogRemoteDataSourceProvider.overrideWithValue(
              _FakeRfiLogRemoteDataSource(report),
            ),
          ],
          child: const MaterialApp(home: RfiLogPreviewDialog(id: 57)),
        ),
      );
      await tester.pumpAndSettle();

      final Text statusWidget = tester.widget<Text>(
        find.text('Rejected (Actuals Cleared)'),
      );
      expect(statusWidget.style?.color, const Color(0xFFDC2626));

      final Finder listScrollable = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;

      await tester.scrollUntilVisible(
        find.text('Cleared from Activity By'),
        300,
        scrollable: listScrollable,
      );
      expect(
        find.text('Reason for Clearing RFI from Activity'),
        findsOneWidget,
      );
      expect(find.text('testing partial rfi radio button'), findsOneWidget);
      expect(find.text('Cleared from Activity By'), findsOneWidget);
      expect(find.text('Nihal'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(DataTable),
        300,
        scrollable: listScrollable,
      );
      final DataTable table = tester.widget<DataTable>(find.byType(DataTable));
      final List<String> headers = table.columns
          .map((DataColumn c) => (c.label as Text).data!)
          .toList();
      expect(headers, rfiLogValidationHistoryHeaders);
      expect(find.text('DHARMENDRA KUMAR'), findsOneWidget);
      expect(find.text('02-12-2026 09:36:04'), findsOneWidget);
    },
  );

  testWidgets(
    'RfiLogPreviewDialog hides cleared-actuals fields when null or blank',
    (WidgetTester tester) async {
      final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
        'reportDetails': <String, dynamic>{
          'rfiStatus': 'Active',
          'rfiId': 'RFI_1',
          'clearActualsRejectedUserName': null,
          'clearActualsRejectedReason': '   ',
        },
        'validationList': const <dynamic>[],
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            rfiLogRemoteDataSourceProvider.overrideWithValue(
              _FakeRfiLogRemoteDataSource(report),
            ),
          ],
          child: const MaterialApp(home: RfiLogPreviewDialog(id: 1)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('RFI Validation Details'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Reason for Clearing RFI from Activity'), findsNothing);
      expect(find.text('Cleared from Activity By'), findsNothing);
      expect(find.text('No validation history found.'), findsOneWidget);
    },
  );

  test(
    'log report parses validationList siteImages, files, and materialDetails',
    () {
      final RfiLogReport report = RfiLogReport.fromJson(<String, dynamic>{
        'reportDetails': <String, dynamic>{
          'rfiId': 'RFI_M_MATCODE_TODO_0004',
          'rfiCategory': 'MATERIAL',
          'rfiRaisedBy': 'Nihal',
          'rfiInspectedBy': 'Pardeep Kumar',
          'rfiVerifiedBy': 'Nihal',
        },
        'materialDetails': <Map<String, dynamic>>[
          <String, dynamic>{'material': 'Cement', 'inspectionQuantity': 34},
        ],
        'validationList': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 41,
            'validationType': 'DY_CE',
            'validatorName': 'Nihal',
            'status': 'APPROVED',
            'siteImages': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 18,
                'originalFileName': '4p.png',
                'imageFileName': 'stored.png',
              },
            ],
            'files': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 16,
                'fileName': 'uuid.pdf',
                'originalFileName': '24223RDSO-B-1636-11.pdf',
              },
            ],
          },
        ],
      });

      expect(report.materialDetails.single.material, 'Cement');
      expect(report.details.rfiRaisedBy, 'Nihal');
      expect(report.details.rfiInspectedBy, 'Pardeep Kumar');
      expect(report.details.rfiVerifiedBy, 'Nihal');
      expect(report.validationList.single.siteImagesText(), '4p.png');
      expect(
        report.validationList.single.filesText(),
        '24223RDSO-B-1636-11.pdf',
      );
      expect(report.lacksValidationAttachments, isFalse);
    },
  );

  test('log actions hide Reopen when reopen-access is false', () {
    expect(ApiConstants.rfiReopenAccessPath, '/rfi/reopen-access');
    expect(rfiCanReopenAccess(<String, dynamic>{'canReopen': true}), isTrue);
    expect(rfiCanReopenAccess(<String, dynamic>{'canReopen': false}), isFalse);
    expect(
      rfiLogRowActions(
        role: RfiUserRole.engineer,
        status: 'INSPECTION_DONE',
        canReopenAccess: false,
        rfiCategory: 'MATERIAL',
      ),
      <RfiLogRowAction>[RfiLogRowAction.uploadAttachments],
    );
    expect(
      rfiLogRowActions(
        role: RfiUserRole.engineer,
        status: 'INSPECTION_DONE',
        canReopenAccess: true,
        rfiCategory: 'MATERIAL',
      ),
      <RfiLogRowAction>[
        RfiLogRowAction.reopenRfi,
        RfiLogRowAction.uploadAttachments,
      ],
    );
    expect(
      rfiLogRowActions(
        role: RfiUserRole.contractor,
        status: 'CREATED',
        canReopenAccess: true,
        rfiCategory: 'WORK',
      ),
      isEmpty,
    );
  });
}

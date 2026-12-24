import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_inspection_flow_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_final_submit_payload.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_flow_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_submit_progress_dialog.dart';

void main() {
  test('saveDraft/finalSubmit data matches web Weight and Area rows', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: 7774,
      rfiId: 8093,
      uploadedBy: 'ENGG',
      location: '',
      chainage: '31590',
      nameOfRepresentative: 'M C SHEKHAR',
      measurements: const <RfiSubmitMeasurement>[
        RfiSubmitMeasurement(
          activityIdFk: 1060,
          activityName: 'Reinforcement & Shuttering',
          measurementType: 'Weight',
          units: 'ton',
          length: '',
          breadth: '',
          height: '',
          weight: '6.97',
          no: '1',
          totalQty: 6.97,
        ),
        RfiSubmitMeasurement(
          activityIdFk: 1060,
          activityName: 'Reinforcement & Shuttering',
          measurementType: 'Area',
          units: 'm²',
          length: '58.553',
          breadth: '0.3',
          height: '',
          weight: '',
          no: '1',
          totalQty: 17.5659,
        ),
      ],
      testInsiteLab: 'VISUAL',
      inspectionStatus: null,
      engineerRemarks: null,
      descriptionEnclosure: '',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
    );
    expect(data['inspectionId'], 7774);
    expect(data['uploadedBy'], 'ENGG');
    expect(data['location'], isNull);
    expect(data['testInsiteLab'], 'VISUAL');
    expect(data['inspectionStatus'], isNull);
    expect(data['supportingDescriptions'], isEmpty);
    expect(data['inspectionMode'], 'ONLINE');
    expect(data['measurements'], <Map<String, dynamic>>[
      <String, dynamic>{
        'activityIdFk': 1060,
        'activityName': 'Reinforcement & Shuttering',
        'component': null,
        'element': null,
        'measurementType': 'Weight',
        'l': null,
        'b': null,
        'h': null,
        'weight': 6.97,
        'units': 'ton',
        'no': 1,
        'totalQty': 6.97,
      },
      <String, dynamic>{
        'activityIdFk': 1060,
        'activityName': 'Reinforcement & Shuttering',
        'component': null,
        'element': null,
        'measurementType': 'Area',
        'l': 58.553,
        'b': 0.3,
        'h': null,
        'weight': null,
        'units': 'm²',
        'no': 1,
        'totalQty': 17.5659,
      },
    ]);
  });

  test('earthwork fields go on finalSubmit data as web numbers when set', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: 1,
      rfiId: 2,
      uploadedBy: 'CON',
      location: '',
      chainage: '',
      nameOfRepresentative: 'A',
      measurements: const <RfiSubmitMeasurement>[],
      testInsiteLab: 'VISUAL',
      inspectionStatus: null,
      engineerRemarks: null,
      descriptionEnclosure: '',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
      includeEarthworkFields: true,
      fddTestPitNos: 'TP-1',
      fieldCompactionPercentage: '33',
      manpowerDeployment: '8',
      mpDeploymentDetails: 'Roller',
    );
    expect(data['fddTestPitNos'], 'TP-1');
    expect(data['fieldCompactionPercentage'], 33);
    expect(data['manpowerDeployment'], '8');
    expect(data['mpDeploymentDetails'], 'Roller');
  });

  test('Blanketing CON finalSubmit keeps earthwork keys null when empty', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: null,
      rfiId: 8131,
      uploadedBy: 'CON',
      location: '',
      chainage: '',
      nameOfRepresentative: 'A',
      measurements: const <RfiSubmitMeasurement>[],
      testInsiteLab: 'LAB_TEST',
      inspectionStatus: null,
      engineerRemarks: null,
      descriptionEnclosure: '',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
      includeEarthworkFields: true,
    );
    expect(data['testInsiteLab'], 'LAB_TEST');
    expect(data['fddTestPitNos'], isNull);
    expect(data['fieldCompactionPercentage'], isNull);
    expect(data['manpowerDeployment'], isNull);
    expect(data['mpDeploymentDetails'], isNull);
  });

  test('Blanketing ENGG finalSubmit matches web 8131 Accepted shape', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: 9001,
      rfiId: 8131,
      uploadedBy: 'ENGG',
      location: '12.34,56.78',
      chainage: '',
      nameOfRepresentative: 'A',
      measurements: const <RfiSubmitMeasurement>[
        RfiSubmitMeasurement(
          activityIdFk: 1,
          activityName: 'Blanketing',
          component: 'Blanketing',
          element: 'CH 34000 to 34100',
          measurementType: 'Number',
          units: 'Nos',
          length: '',
          breadth: '',
          height: '',
          weight: '',
          no: '11',
          totalQty: 11,
        ),
      ],
      testInsiteLab: 'LAB_TEST',
      inspectionStatus: 'Accepted',
      engineerRemarks: '',
      descriptionEnclosure: '',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
      includeEarthworkFields: true,
    );
    expect(data['uploadedBy'], 'ENGG');
    expect(data['testInsiteLab'], 'LAB_TEST');
    expect(data['inspectionStatus'], 'Accepted');
    expect(data['engineerRemarks'], isNull);
    expect(data['descriptionEnclosure'], '');
    expect(data['supportingDescriptions'], isEmpty);
    expect(data['inspectionMode'], 'ONLINE');
    expect(data['chainage'], isNull);
    expect(data['fddTestPitNos'], isNull);
    expect(data['fieldCompactionPercentage'], isNull);
    expect(data['manpowerDeployment'], isNull);
    expect(data['mpDeploymentDetails'], isNull);
    // ENGG multipart is selfie + data only; payload has no testReport key.
    expect(data.containsKey('testReport'), isFalse);
  });

  test('finalSubmit data matches the web payload for RFI 105', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: 89,
      rfiId: 105,
      uploadedBy: 'CON',
      location: '1-',
      chainage: '',
      nameOfRepresentative: 'KOUSTAV PAL',
      measurements: const <RfiSubmitMeasurement>[
        RfiSubmitMeasurement(
          activityIdFk: 1887,
          activityName: 'Reinforcement & Shuttering',
          measurementType: 'Percent',
          units: '%',
          length: '',
          breadth: '',
          height: '',
          weight: '',
          no: '',
          totalQty: 40.0,
        ),
        RfiSubmitMeasurement(
          activityIdFk: 1888,
          activityName: 'Concreting',
          measurementType: 'Number',
          units: 'Nos',
          length: '',
          breadth: '',
          height: '',
          weight: '',
          no: '3',
          totalQty: 3.0,
        ),
      ],
      testInsiteLab: 'VISUAL',
      inspectionStatus: null,
      engineerRemarks: null,
      descriptionEnclosure: '',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
    );
    expect(data, <String, dynamic>{
      'inspectionId': 89,
      'rfiId': 105,
      'uploadedBy': 'CON',
      'location': '1-',
      'chainage': null,
      'nameOfRepresentative': 'KOUSTAV PAL',
      'measurements': <Map<String, dynamic>>[
        <String, dynamic>{
          'activityIdFk': 1887,
          'activityName': 'Reinforcement & Shuttering',
          'component': null,
          'element': null,
          'measurementType': 'Percent',
          'l': null,
          'b': null,
          'h': null,
          'weight': null,
          'units': '%',
          'no': null,
          'totalQty': 40,
        },
        <String, dynamic>{
          'activityIdFk': 1888,
          'activityName': 'Concreting',
          'component': null,
          'element': null,
          'measurementType': 'Number',
          'l': null,
          'b': null,
          'h': null,
          'weight': null,
          'units': 'Nos',
          'no': 3,
          'totalQty': 3,
        },
      ],
      'testInsiteLab': 'VISUAL',
      'inspectionStatus': null,
      'engineerRemarks': null,
      'descriptionEnclosure': '',
      'supportingDescriptions': <String>[],
      'inspectionMode': 'ONLINE',
    });
  });

  test('contractor after return keeps status and engineer remarks', () {
    final Map<String, dynamic> data = buildRfiFinalSubmitPayload(
      inspectionId: 7775,
      rfiId: 8097,
      uploadedBy: 'CON',
      location: 'abc',
      chainage: '',
      nameOfRepresentative: 'M C SHEKHAR',
      measurements: const <RfiSubmitMeasurement>[
        RfiSubmitMeasurement(
          activityIdFk: 917,
          activityName: 'Reinforcement & Shuttering',
          measurementType: 'Number',
          units: 'Nos',
          length: '',
          breadth: '',
          height: '',
          weight: '',
          no: '2',
          totalQty: 2,
        ),
      ],
      testInsiteLab: 'VISUAL',
      inspectionStatus: 'Returned_For_Rectification',
      engineerRemarks: 'check again ---',
      descriptionEnclosure: 'resubmit ',
      supportingDescriptions: const <String>[],
      inspectionMode: 'ONLINE',
    );
    expect(data['uploadedBy'], 'CON');
    expect(data['location'], 'abc');
    expect(data['inspectionStatus'], 'Returned_For_Rectification');
    expect(data['engineerRemarks'], 'check again ---');
    expect(data['descriptionEnclosure'], 'resubmit ');
  });

  test('txnId is epoch millis plus a 3-digit suffix', () {
    final String id = rfiStampTxnId(
      now: DateTime.fromMillisecondsSinceEpoch(1794554248616),
      random: 44,
    );
    expect(id, '1794554248616044');
  });

  test('stamp reply: success passes, anything else fails', () {
    expect(
      rfiStampResult(
        '{"message":"Contractor e-sign successfully from XML","status":"success"}',
      ),
      'Contractor e-sign successfully from XML',
    );
    expect(
      () => rfiStampResult('{"status":"error","message":"No XML"}'),
      throwsA(isA<StateError>()),
    );
  });

  test('stamping is skipped only when RFI is not required', () {
    expect(rfiRequiresStamp('Yes'), isTrue);
    expect(rfiRequiresStamp(''), isTrue);
    expect(rfiRequiresStamp('No'), isFalse);
  });

  test('PDF dates match the web format', () {
    expect(rfiPdfServerDate('13-11-2026 11:02'), '13/11/2026 11:02');
    expect(rfiPdfTimestamp(DateTime(2026, 11, 13, 12, 47)), '13/11/2026 12:47');
    expect(rfiPdfQuantity(40), '40');
    expect(rfiPdfQuantity(2.5), '2.5');
  });

  test('PDF submitted-on fields use submission and inspection dates', () {
    expect(rfiPdfServerDate('31-10-2026'), '31/10/2026');
    expect(
      rfiPdfInspectionSubmittedOn('02-11-2026', '14:29'),
      '02/11/2026 14:29',
    );
    expect(rfiPdfInspectionSubmittedOn('02-11-2026', ''), '02/11/2026');
    expect(rfiPdfInspectionSubmittedOn('', '14:29'), '');
  });

  test('step failure messages name the step', () {
    expect(
      rfiSubmitStepMessage(
        RfiSubmitStepFailure(RfiSubmitStep.stamp, StateError('No XML')),
      ),
      startsWith('E-sign failed'),
    );
  });

  testWidgets('progress dialog shows the five web steps', (
    WidgetTester tester,
  ) async {
    final RfiSubmitProgress progress = RfiSubmitProgress()
      ..update(RfiSubmitStep.session, RfiStepStatus.done)
      ..update(RfiSubmitStep.pdf, RfiStepStatus.done)
      ..update(RfiSubmitStep.upload, RfiStepStatus.active);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RfiSubmitProgressDialog(progress: progress)),
      ),
    );
    expect(find.text('Submitting Inspection'), findsOneWidget);
    for (final RfiSubmitStep step in progress.steps) {
      expect(find.text(step.label), findsOneWidget);
    }
    expect(find.text('Completed'), findsNWidgets(2));
    expect(find.text('Processing...'), findsOneWidget);
    expect(find.text('Waiting'), findsNWidgets(2));
    progress.fail('E-sign failed: No XML');
    await tester.pump();
    expect(find.text('Close'), findsOneWidget);
  });
}

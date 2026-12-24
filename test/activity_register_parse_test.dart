import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_parse.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';

void main() {
  group('parseActivityRegisterPermissions', () {
    test('reads flags', () {
      final ActivityRegisterPermissions permissions =
          parseActivityRegisterPermissions(<String, dynamic>{
            'canView': true,
            'canEdit': true,
            'canDelete': false,
            'canClearActuals': 'Yes',
          });
      expect(permissions.canView, isTrue);
      expect(permissions.canEdit, isTrue);
      expect(permissions.canDelete, isFalse);
      expect(permissions.canClearActuals, isTrue);
    });
  });

  group('contracts → projects grouping', () {
    test('derives unique projects and contract labels like the web', () {
      final List<ActivityRegisterContract>
      contracts = parseActivityRegisterContracts(<Map<String, dynamic>>[
        <String, dynamic>{
          'contractId': 'P01EN01',
          'contractShortName': 'New Broad gauge line Between KM 25.4 & KM 66.4',
          'projectId': 'P01',
          'projectName': 'Tumkuru - Chitradurga - Davangere New Line Project',
        },
        <String, dynamic>{
          'contractId': 'P01EN02',
          'contractShortName': 'Other package',
          'projectId': 'P01',
          'projectName': 'Tumkuru - Chitradurga - Davangere New Line Project',
        },
        <String, dynamic>{
          'contractId': 'P02EN01',
          'contractShortName': 'Bagalkot package',
          'projectId': 'P02',
          'projectName': 'Bagalkot–Kudachi New Railway Line',
        },
      ]);
      expect(contracts, hasLength(3));
      expect(
        contracts.first.contractLabel,
        'P01EN01 - New Broad gauge line Between KM 25.4 & KM 66.4',
      );
      expect(
        contracts.first.projectLabel,
        'Tumkuru - Chitradurga - Davangere New Line Project',
      );

      final ActivityRegisterSnapshot snapshot = ActivityRegisterSnapshot(
        contracts: contracts,
      );
      final List<ActivityRegisterOption> projects = snapshot
          .projectsFromContracts();
      expect(projects, hasLength(2));
      expect(projects.map((ActivityRegisterOption o) => o.id).toSet(), <String>{
        'P01',
        'P02',
      });
      expect(
        projects.map((ActivityRegisterOption o) => o.label).toSet(),
        <String>{
          'Tumkuru - Chitradurga - Davangere New Line Project',
          'Bagalkot–Kudachi New Railway Line',
        },
      );

      final List<ActivityRegisterOption> forP01 = snapshot.contractsForProject(
        'P01',
      );
      expect(forP01, hasLength(2));
      expect(forP01.first.id, anyOf('P01EN01', 'P01EN02'));
    });
  });

  group('structure parsers', () {
    test('skips mostly-null structure_type rows', () {
      final List<ActivityRegisterOption> types =
          parseActivityRegisterStructureTypes(<Map<String, dynamic>>[
            <String, dynamic>{'structure_type': null, 'other': 'noise'},
            <String, dynamic>{'structure_type': 'Minor Bridge'},
            <String, dynamic>{'structure_type': 'Minor Bridge'},
            <String, dynamic>{'structure_type': 'ROB'},
            <String, dynamic>{'structure_type': ''},
          ]);
      expect(
        types.map((ActivityRegisterOption o) => o.label).toList(),
        <String>['Minor Bridge', 'ROB'],
      );
    });

    test('uses structure_id and strip_chart display name', () {
      final List<ActivityRegisterOption> structures =
          parseActivityRegisterStructures(<Map<String, dynamic>>[
            <String, dynamic>{
              'structure_id': null,
              'strip_chart_structure_id_fk': null,
            },
            <String, dynamic>{
              'structure_id': '112',
              'strip_chart_structure_id_fk': 'MNB 112 CH 61154 (PSC Slab)',
            },
            <String, dynamic>{
              'structure_id': '78',
              'strip_chart_structure_id_fk': 'MNB 78 CH 49381 (PSC Slab)',
            },
          ]);
      expect(structures, hasLength(2));
      expect(structures.first.id, '112');
      expect(structures.first.label, 'MNB 112 CH 61154 (PSC Slab)');
      expect(structures[1].id, '78');
      expect(structures[1].label, 'MNB 78 CH 49381 (PSC Slab)');
    });
  });

  group('buildActivityRegisterActivitiesQuery', () {
    test('sends contractId and optional structure display name', () {
      expect(
        buildActivityRegisterActivitiesQuery(contractId: 'P01EN01'),
        <String, dynamic>{'contractId': 'P01EN01'},
      );
      expect(
        buildActivityRegisterActivitiesQuery(
          contractId: 'P01EN01',
          structureType: 'Minor Bridge',
          structure: 'MNB 112 CH 61154 (PSC Slab)',
        ),
        <String, dynamic>{
          'contractId': 'P01EN01',
          'structureType': 'Minor Bridge',
          'structure': 'MNB 112 CH 61154 (PSC Slab)',
        },
      );
      expect(
        buildActivityRegisterActivitiesQuery(
          contractId: ' P01EN01 ',
          structureType: '  ',
          structure: '',
        ),
        <String, dynamic>{'contractId': 'P01EN01'},
      );
    });
  });

  group('parseActivityRegisterUnits', () {
    test('parses the JSON array from GET /api/activity-register/units', () {
      expect(
        parseActivityRegisterUnits(<dynamic>['%', 'Cum', 'Rmt', 'Tkm']),
        <String>['%', 'Cum', 'Rmt', 'Tkm'],
      );
    });
  });

  group('parseActivityRegisterActivities', () {
    test('parses list row and derived progress fields', () {
      final List<ActivityRow> rows = parseActivityRegisterActivities(
        <Map<String, dynamic>>[
          <String, dynamic>{
            'activityId': 958,
            'taskCode': 'MNB_25631_RWALL_RW1_RNFSHT',
            'component': 'Return Wall',
            'componentId': 'Return Wall 1',
            'activityName': 'Reinforcement & Shuttering',
            'unit': '%',
            'scope': 150.00,
            'completed': 144.00,
            'weightage': 260.30,
            'baselineStart': '2026-09-21',
            'baselineFinish': '2026-09-25',
            'expectedStart': '2026-09-21',
            'expectedFinish': '2026-10-02',
            'actualStart': '2026-12-05',
            'actualFinish': null,
            'lastUpdatedOn': '2026-12-09T13:22:56',
            'status': 'Active',
            'progressCount': 1,
            'structureType': 'Minor Bridge',
            'structure': 'MNB 25 CH 25631 (RCC BOX)',
          },
        ],
      );
      expect(rows, hasLength(1));
      final ActivityRow row = rows.first;
      expect(row.activityId, 958);
      expect(row.completed, 144);
      expect(row.completionPercent.toStringAsFixed(2), '96.00');
      expect(row.balance, 6);
      expect(row.canDelete, isFalse);
      expect(row.canClearActuals, isTrue);
    });
  });

  group('labels', () {
    test('maps RFI statuses like the web', () {
      expect(activityRegisterRfiStatusLabel('INSPECTION_DONE'), 'Closed');
      expect(
        activityRegisterRfiStatusLabel('VALIDATION_PENDING'),
        'Validation Pending',
      );
      expect(activityRegisterRfiStatusLabel('REJECTED'), 'Rejected');
      expect(activityRegisterRfiStatusLabel('OPEN'), 'OPEN');
    });

    test('clear fate labels are Clear / Keep Valid', () {
      expect(
        activityRegisterClearFateLabel(
          selected: false,
          source: 'RFI',
          otherActivities: 0,
        ),
        'Keep Valid',
      );
      expect(
        activityRegisterClearFateLabel(
          selected: true,
          source: 'MANUAL',
          otherActivities: 0,
        ),
        'Clear',
      );
      expect(
        activityRegisterClearFateLabel(
          selected: true,
          source: 'RFI',
          otherActivities: 2,
        ),
        'Clear',
      );
      expect(
        activityRegisterClearFateLabel(
          selected: true,
          source: 'RFI',
          otherActivities: 0,
        ),
        'Clear',
      );
      expect(
        activityRegisterClearActualsConfirmMessage(
          clearType: ActivityClearType.partial,
          selectedCount: 2,
        ),
        'Clear the actuals of 2 selected RFI record(s)?',
      );
      expect(
        activityRegisterClearActualsConfirmMessage(
          clearType: ActivityClearType.full,
          selectedCount: 60,
        ),
        'Clear the actuals of all RFI record(s)?',
      );
      expect(activityRegisterGroupedQuantity(289.82), '289.82');
      expect(activityRegisterGroupedQuantity(6857.29), '6,857.29');
    });

    test('client search matches documented fields', () {
      const ActivitySearchFields fields = ActivitySearchFields(
        taskCode: 'MNB_25631',
        component: 'Return Wall',
        componentId: 'Return Wall 1',
        activityName: 'Reinforcement',
        unit: '%',
      );
      expect(activityRegisterMatchesSearch(fields, 'return'), isTrue);
      expect(activityRegisterMatchesSearch(fields, 'rnf'), isFalse);
      expect(activityRegisterMatchesSearch(fields, '%'), isTrue);
      expect(activityRegisterMatchesSearch(fields, ''), isTrue);
    });

    test('formats list dates like the web', () {
      expect(activityRegisterDisplayDate('2026-03-28'), '28-Mar-2026');
      expect(
        activityRegisterDisplayDateTime('2026-08-13T12:53:00'),
        '13-Aug-2026 12:53',
      );
    });

    test('formats current scope with thousands separators', () {
      expect(activityRegisterScopeInput(2362.5), '2362.5');
      expect(activityRegisterScopeInput(150.0), '150');
      expect(activityRegisterScopeLabel(2362.5), '2,362.5');
      expect(activityRegisterScopeLabel(3937.4), '3,937.4');
      expect(activityRegisterScopeLabel(91753.4), '91,753.4');
      expect(activityRegisterScopeLabel(150), '150');
      expect(activityRegisterScopeLabel(0.5), '0.5');
      expect(activityRegisterScopeLabel(1000000), '1,000,000');
      expect(activityRegisterScopeLabel(-12.5), '-12.5');
      expect(activityRegisterScopeLabel(null), '—');
    });

    test('entries label matches the web footer', () {
      expect(
        activityRegisterEntriesLabel(from: 1, to: 10, total: 4915),
        'Showing 1 – 10 of 4915 entries',
      );
      expect(
        activityRegisterEntriesLabel(from: 0, to: 0, total: 0),
        'Showing 0 – 0 of 0 entries',
      );
    });
  });

  group('validateActivityEdit', () {
    final ActivityRow original = ActivityRow(
      activityId: 1,
      taskCode: 'T1',
      component: 'C',
      componentId: 'C1',
      activityName: 'A',
      unit: '%',
      scope: 100,
      completed: 40,
      weightage: null,
      baselineStart: '2026-01-01',
      baselineFinish: '2026-01-10',
      expectedStart: '2026-01-01',
      expectedFinish: '2026-01-10',
      actualStart: '2026-01-02',
      actualFinish: '',
      lastUpdatedOn: '',
      status: 'Active',
      progressCount: 1,
      structureType: '',
      structure: '',
    );

    test('requires reason and rejects scope below completed when changed', () {
      expect(
        validateActivityEdit(
          original: original,
          unit: '%',
          scopeText: '30',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: '',
          confirmUnitChange: false,
        ).message,
        'Change reason is required',
      );
      expect(
        validateActivityEdit(
          original: original,
          unit: '%',
          scopeText: '30',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: 'Adjust',
          confirmUnitChange: false,
        ).message,
        'Scope cannot be less than completed quantity (40)',
      );
    });

    test('requires unit-change confirmation when progress exists', () {
      expect(
        validateActivityEdit(
          original: original,
          unit: 'Cum',
          scopeText: '100',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: 'Unit change',
          confirmUnitChange: false,
        ).message,
        'Please confirm the unit change',
      );
      expect(
        validateActivityEdit(
          original: original,
          unit: 'Cum',
          scopeText: '100',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: 'Unit change',
          confirmUnitChange: true,
        ).isValid,
        isTrue,
      );
    });

    test('reports no changes when unit, scope, and dates are the same', () {
      const ActivityRow row = ActivityRow(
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
        lastUpdatedOn: '',
        status: 'Active',
        progressCount: 0,
        structureType: '',
        structure: '',
      );
      expect(
        activityRegisterEditFieldsUnchanged(
          original: row,
          unit: 'Cum',
          scopeText: '2362.50',
          expectedStart: '2026-07-26T00:00:00',
          expectedFinish: '2026-11-22',
        ),
        isTrue,
      );
      expect(
        validateActivityEdit(
          original: row,
          unit: 'Cum',
          scopeText: '2362.5',
          expectedStart: '2026-07-26',
          expectedFinish: '2026-11-22',
          reason: 'testing',
          confirmUnitChange: false,
        ).message,
        activityRegisterNoChangesMessage,
      );
      expect(
        activityRegisterEditFieldsUnchanged(
          original: row,
          unit: 'Cum',
          scopeText: '2362.6',
          expectedStart: '2026-07-26',
          expectedFinish: '2026-11-22',
        ),
        isFalse,
      );
    });

    test('builds the modify scope and schedule PUT body', () {
      const ActivityRow row = ActivityRow(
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
        expectedStart: '2026-07-26T00:00:00',
        expectedFinish: '2026-11-22',
        actualStart: '',
        actualFinish: '',
        lastUpdatedOn: '',
        status: 'Active',
        progressCount: 0,
        structureType: '',
        structure: '',
      );
      final Map<String, dynamic> body = buildActivityRegisterUpdateDraft(
        original: row,
        unit: 'Cum',
        scopeText: '2362.6',
        expectedStart: '2026-07-26',
        expectedFinish: '2026-11-22T00:00:00',
        reason: ' testing ',
        confirmUnitChange: true,
      ).toJson();
      expect(body, <String, dynamic>{
        'unit': 'Cum',
        'scope': double.parse('2362.6'),
        'expectedStart': '2026-07-26',
        'expectedFinish': '2026-11-22',
        'reason': 'testing',
        'confirmUnitChange': false,
      });
      expect(body['scope'], isA<num>());
      expect(body['scope'], isNot(isA<String>()));

      const ActivityRow progressed = ActivityRow(
        activityId: 8,
        taskCode: 'T',
        component: 'C',
        componentId: 'C1',
        activityName: 'A',
        unit: '%',
        scope: 100,
        completed: 40,
        weightage: null,
        baselineStart: '2026-01-01',
        baselineFinish: '2026-01-10',
        expectedStart: '2026-01-01',
        expectedFinish: '2026-01-10',
        actualStart: '',
        actualFinish: '',
        lastUpdatedOn: '',
        status: 'Active',
        progressCount: 1,
        structureType: '',
        structure: '',
      );
      expect(
        buildActivityRegisterUpdateDraft(
          original: progressed,
          unit: 'Cum',
          scopeText: '100',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: 'Unit change',
          confirmUnitChange: true,
        ).toJson()['confirmUnitChange'],
        isTrue,
      );
      expect(
        buildActivityRegisterUpdateDraft(
          original: progressed,
          unit: '%',
          scopeText: '100',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-10',
          reason: 'Dates',
          confirmUnitChange: true,
        ).toJson()['confirmUnitChange'],
        isFalse,
      );
    });

    test('allows date-only edit when completed exceeds old scope', () {
      final ActivityRow legacy = ActivityRow(
        activityId: 2,
        taskCode: 'T2',
        component: 'C',
        componentId: 'C1',
        activityName: 'A',
        unit: '%',
        scope: 20,
        completed: 40,
        weightage: null,
        baselineStart: '2026-01-01',
        baselineFinish: '2026-01-10',
        expectedStart: '2026-01-01',
        expectedFinish: '2026-01-10',
        actualStart: '2026-01-02',
        actualFinish: '',
        lastUpdatedOn: '',
        status: 'Active',
        progressCount: 1,
        structureType: '',
        structure: '',
      );
      expect(
        validateActivityEdit(
          original: legacy,
          unit: '%',
          scopeText: '20',
          expectedStart: '2026-01-01',
          expectedFinish: '2026-01-20',
          reason: 'Dates only',
          confirmUnitChange: false,
        ).isValid,
        isTrue,
      );
    });
  });

  group('validateClearActuals', () {
    test('enforces type and selection rules', () {
      expect(
        validateClearActuals(
          clearType: null,
          selectedKeys: const <String>[],
          reason: 'Fix',
          hasClearableRows: true,
        ).message,
        'Please select Clear Actuals Type',
      );
      expect(
        validateClearActuals(
          clearType: ActivityClearType.partial,
          selectedKeys: const <String>[],
          reason: 'Fix',
          hasClearableRows: true,
        ).message,
        'Please select at least one RFI to clear',
      );
      expect(
        validateClearActuals(
          clearType: ActivityClearType.full,
          selectedKeys: const <String>[],
          reason: 'Fix',
          hasClearableRows: true,
        ).isValid,
        isTrue,
      );
    });
  });

  group('parse clearable / revisions', () {
    test('parses clearable rows and message', () {
      final List<ActivityClearableRfi> rows =
          parseActivityRegisterClearableRfis(<Map<String, dynamic>>[
            <String, dynamic>{
              'key': '8122',
              'source': 'RFI',
              'rfiId': 8122,
              'rfiNumber': 'RFI_W_001',
              'quantity': 144,
              'otherActivities': 0,
              'status': 'INSPECTION_DONE',
            },
            <String, dynamic>{
              'key': '3154',
              'source': 'RFI_NOT_FOUND',
              'rfiId': 3154,
              'rfiNumber': null,
              'inspectionDate': null,
              'closedDate': null,
              'inspectedBy': null,
              'closedBy': null,
              'quantity': 289.82,
              'remarks': null,
              'status': null,
              'otherActivities': 0,
            },
            <String, dynamic>{
              'key': '9001',
              'source': 'MANUAL',
              'rfiId': null,
              'rfiNumber': null,
              'quantity': 10,
              'otherActivities': 0,
            },
          ]);
      expect(rows, hasLength(3));
      expect(rows[0].displayName, 'RFI_W_001');
      expect(rows[1].displayName, 'RFI 3154 (not found)');
      expect(rows[1].quantity, 289.82);
      expect(rows[2].displayName, 'Manual entries');
      expect(
        parseActivityRegisterMessage(<String, dynamic>{
          'message': 'Actuals cleared successfully. 1 RFI(s) rejected',
        }),
        'Actuals cleared successfully. 1 RFI(s) rejected',
      );
    });

    test('builds clear-actuals PARTIAL and FULL bodies', () {
      expect(
        buildActivityRegisterClearActualsBody(
          clearType: ActivityClearType.partial,
          keys: const <String>['3154', '3156'],
          reason: 'dev testing',
        ),
        <String, dynamic>{
          'clearType': 'PARTIAL',
          'keys': <String>['3154', '3156'],
          'reason': 'dev testing',
        },
      );
      expect(
        buildActivityRegisterClearActualsBody(
          clearType: ActivityClearType.full,
          keys: const <String>['3154', '3156'],
          reason: 'dev testing',
        ),
        <String, dynamic>{
          'clearType': 'FULL',
          'keys': <String>[],
          'reason': 'dev testing',
        },
      );
    });

    test('sorts revisions newest first', () {
      final List<ActivityRevision> revisions = parseActivityRegisterRevisions(
        <Map<String, dynamic>>[
          <String, dynamic>{
            'revisionNo': 1,
            'changedAt': '2026-12-01T10:00:00',
            'changedBy': 'A',
            'action': 'EDIT',
            'changes': <Map<String, dynamic>>[],
            'reason': 'first',
          },
          <String, dynamic>{
            'revisionNo': 3,
            'changedAt': '2026-12-08T10:09:29',
            'changedBy': 'B',
            'action': 'CLEAR_ACTUALS',
            'changes': <Map<String, dynamic>>[
              <String, dynamic>{
                'field': 'Completed',
                'oldValue': '144',
                'newValue': '0',
              },
            ],
            'reason': 'latest',
          },
        ],
      );
      expect(revisions.first.revisionNo, 3);
      expect(revisions.first.action, 'CLEAR_ACTUALS');
    });
  });

  group('activity detail, RFIs, revisions, delete body', () {
    test('parses the activity detail payload', () {
      final ActivityRow activity =
          parseActivityRegisterActivity(<String, dynamic>{
            'activityId': 3718,
            'taskCode': 'BLKT_S1_BLKT_SS1',
            'component': 'Blanketing',
            'componentId': 'CH 25400 to CH 26000',
            'activityName': 'Blanketing',
            'unit': 'Cum',
            'scope': 2362.7,
            'completed': 0,
            'weightage': 995.3,
            'baselineStart': '2026-07-26',
            'baselineFinish': '2026-11-22',
            'expectedStart': '2026-07-26',
            'expectedFinish': '2026-11-22',
            'actualStart': null,
            'actualFinish': null,
            'lastUpdatedOn': '2026-12-17T22:43:30',
            'status': 'Active',
            'progressCount': 0,
            'structureType': 'Blanketing',
            'structure': 'CH 25400 to CH 34000',
          });
      expect(activity.activityId, 3718);
      expect(activity.structure, 'CH 25400 to CH 34000');
      expect(activity.weightage, 995.3);
      expect(activity.actualStart, isEmpty);
      expect(activityRegisterCompletionLabel(activity), '0.00 %');
      expect(
        activityRegisterQuantityWithUnit(activity.completed, activity.unit),
        '0 Cum',
      );
      expect(
        activityRegisterQuantityWithUnit(activity.balance, activity.unit),
        '2,362.7 Cum',
      );
      expect(activityRegisterShownScope(activity.scope), '2,362.7');
      expect(activityRegisterShownScope(activity.weightage), '995.3');
      expect(activityRegisterShownDate(activity.baselineStart), '26-Jul-2026');
      expect(activityRegisterShownDate(activity.actualStart), '-');
    });

    test('completion is 0.00 % when scope is empty and balance stays at 0', () {
      const ActivityRow activity = ActivityRow(
        activityId: 1,
        taskCode: 'T',
        component: 'C',
        componentId: 'C1',
        activityName: 'A',
        unit: 'Cum',
        scope: null,
        completed: 5,
        weightage: null,
        baselineStart: '',
        baselineFinish: '',
        expectedStart: '',
        expectedFinish: '',
        actualStart: '',
        actualFinish: '',
        lastUpdatedOn: '',
        status: 'Active',
        progressCount: 0,
        structureType: '',
        structure: '',
      );
      expect(activity.completionPercent, 0);
      expect(activityRegisterCompletionLabel(activity), '0.00 %');
      expect(activity.balance, 0);
      expect(
        activityRegisterQuantityWithUnit(activity.balance, activity.unit),
        '0 Cum',
      );
      expect(activityRegisterShownScope(null), '-');
    });

    test('parses linked RFIs and keeps unmapped status text', () {
      final List<ActivityLinkedRfi> rfis = parseActivityRegisterLinkedRfis(
        <Map<String, dynamic>>[
          <String, dynamic>{
            'rfiId': 8158,
            'rfiNumber': 'RFI_W_BLKT_S1_BLKT_SS1_0001',
            'inspectionDate': '2026-12-17',
            'closedDate': null,
            'inspectedBy': null,
            'closedBy': null,
            'quantity': 140,
            'remarks': 'Testing',
            'status': 'CREATED',
          },
        ],
      );
      expect(rfis, hasLength(1));
      expect(rfis.single.rfiNumber, 'RFI_W_BLKT_S1_BLKT_SS1_0001');
      expect(rfis.single.closedDate, isEmpty);
      expect(rfis.single.quantity, 140);
      expect(activityRegisterRfiStatusLabel(rfis.single.status), 'CREATED');
      expect(
        activityRegisterShownDate(rfis.single.inspectionDate),
        '17-Dec-2026',
      );
      expect(activityRegisterShownDate(rfis.single.closedDate), '-');
    });

    test('flattens multi-change revisions and CREATE, newest first', () {
      final List<ActivityRevision> revisions = parseActivityRegisterRevisions(
        <Map<String, dynamic>>[
          <String, dynamic>{
            'revisionNo': 1,
            'changedAt': '2026-08-13T12:27:00',
            'changedBy': 'Nihal',
            'action': 'CREATE',
            'changes': <Map<String, dynamic>>[
              <String, dynamic>{
                'field': 'Initial Creation',
                'oldValue': null,
                'newValue':
                    'Unit: Cum, Scope: 2362.50, BL: 2026-07-26 to 2026-11-22',
              },
            ],
            'reason': 'Activity added from approved baseline (P6 upload)',
          },
          <String, dynamic>{
            'revisionNo': 3,
            'changedAt': '2026-12-17T22:43:30',
            'changedBy': 'Nihal',
            'action': 'EDIT',
            'changes': <Map<String, dynamic>>[
              <String, dynamic>{
                'field': 'Scope',
                'oldValue': '2362.6',
                'newValue': '2362.7',
              },
            ],
            'reason': 'testing',
          },
          <String, dynamic>{
            'revisionNo': 2,
            'changedAt': '2026-12-17T22:28:00',
            'changedBy': 'Nihal',
            'action': 'EDIT',
            'changes': <Map<String, dynamic>>[
              <String, dynamic>{
                'field': 'Scope',
                'oldValue': '2362.5',
                'newValue': '2362.6',
              },
              <String, dynamic>{
                'field': 'Exp. Finish',
                'oldValue': '2026-11-22',
                'newValue': '2026-11-30',
              },
            ],
            'reason': 'testing',
          },
        ],
      );
      final List<ActivityRevisionLine> lines = flattenActivityRegisterRevisions(
        revisions,
      );
      expect(lines.map((ActivityRevisionLine line) => line.revisionNo), <int>[
        3,
        2,
        2,
        1,
      ]);
      expect(lines.first.newest, isTrue);
      expect(lines[1].newest, isFalse);
      expect(lines[1].field, 'Scope');
      expect(lines[1].reason, 'testing');
      expect(lines[1].changedBy, 'Nihal');
      expect(lines[2].field, 'Exp. Finish');
      expect(lines[2].previousValue, '2026-11-22');
      expect(lines[2].revisedValue, '2026-11-30');
      expect(lines[2].revisionNo, lines[1].revisionNo);
      expect(lines[2].changedAt, lines[1].changedAt);
      expect(lines.last.field, 'Initial Creation');
      expect(lines.last.previousValue, isEmpty);
      expect(activityRegisterShownValue(lines[2].previousValue), '22-Nov-2026');
      expect(activityRegisterShownValue(lines.last.previousValue), '-');
      expect(
        activityRegisterShownDateTime(lines.first.changedAt),
        '17-Dec-2026 22:43',
      );

      final List<ActivityRevisionLine> created =
          flattenActivityRegisterRevisions(<ActivityRevision>[
            const ActivityRevision(
              revisionNo: 1,
              changedAt: '2026-08-13T12:27:00',
              changedBy: 'Nihal',
              action: 'CREATE',
              changes: <ActivityRevisionChange>[],
              reason: 'Activity added from approved baseline (P6 upload)',
            ),
          ]);
      expect(created.single.field, 'Initial Creation');
      expect(created.single.newest, isTrue);
      expect(
        activityRegisterComponentSummary(
          component: 'Blanketing',
          componentId: 'CH 25400 to CH 26000',
        ),
        'Blanketing (CH 25400 to CH 26000)',
      );
    });

    test('delete body is only the trimmed reason', () {
      expect(buildActivityRegisterDeleteBody('testing ---'), <String, dynamic>{
        'reason': 'testing ---',
      });
      expect(
        buildActivityRegisterDeleteBody('  testing ---  '),
        <String, dynamic>{'reason': 'testing ---'},
      );
      expect(
        validateActivityDeleteReason('').message,
        'Reason for deletion is required',
      );
      expect(
        validateActivityDeleteReason('x' * 501).message,
        'Reason must be 500 characters or fewer',
      );
    });
  });
}

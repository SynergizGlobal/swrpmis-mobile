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

    test('clear fate labels', () {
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
        'Clear (RFI kept)',
      );
      expect(
        activityRegisterClearFateLabel(
          selected: true,
          source: 'RFI',
          otherActivities: 0,
        ),
        'Reject (Clear)',
      );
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
          ]);
      expect(rows.single.displayName, 'RFI_W_001');
      expect(
        parseActivityRegisterMessage(<String, dynamic>{
          'message': 'Actuals cleared successfully. 1 RFI(s) rejected',
        }),
        'Actuals cleared successfully. 1 RFI(s) rejected',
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
}

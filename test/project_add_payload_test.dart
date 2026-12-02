import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/projects/domain/project_add_payload.dart';

void main() {
  test('buildProjectAddRequestBody encodes parallel arrays and null ids', () {
    final Map<String, dynamic> body = buildProjectAddRequestBody(
      ProjectAddPayloadInput(
        projectName: 'abc',
        planHeadNumber: '2132',
        projectStatus: 'Open',
        projectTypeId: '2',
        railwayZone: 'SWR',
        sanctionedYear: '2015-16',
        sanctionedAmount: 1232,
        sanctionedCommissioningDate: DateTime(2026, 12, 2),
        pbItemNumber: '909090',
        actualCompletionCost: 989898,
        actualCompletionDate: DateTime(2026, 12, 2),
        benefits: 'dev test',
        remarks: 'testing',
        fromChainage: 120,
        toChainage: 122,
        proposedLength: '99',
        blockSections: const <ProjectBlockSectionInput>[
          ProjectBlockSectionInput(
            name: '123abc',
            fromChainage: '22',
            toChainage: '23',
          ),
          ProjectBlockSectionInput(
            name: 'abc',
            fromChainage: '24',
            toChainage: '29',
          ),
        ],
        completionCosts: <ProjectCompletionCostInput>[
          const ProjectCompletionCostInput(
            estimatedCost: '',
          ),
          ProjectCompletionCostInput(
            date: DateTime(2026, 12, 2),
            estimatedCost: '9999',
            revisedDate: DateTime(2026, 12, 9),
          ),
          ProjectCompletionCostInput(
            date: DateTime(2026, 12, 1),
            estimatedCost: '89898',
            revisedDate: DateTime(2026, 12, 18),
          ),
        ],
      ),
    );

    expect(body['division_id'], isNull);
    expect(body['section_id'], isNull);
    expect(body['project_type_id'], '2');
    expect(body['sanctioned_amount'], 1232);
    expect(body['from_chainage'], 120);
    expect(body['proposed_length'], '99');
    expect(body['block_section_names'], <String>['123abc', 'abc']);
    expect(body['block_from_chainages'], <String>['22', '24']);
    expect(body['block_to_chainages'], <String>['23', '29']);
    expect(body['block_commissioning_dates'], <dynamic>[null, null]);
    expect(body['sanctioned_commissioning_date'], '2026-12-02');
    expect(body['completion_dates'], <dynamic>[
      '2026-12-02',
      '2026-12-01',
    ]);
    expect(body['estimated_completion_costs'], <dynamic>[9999, 89898]);
    expect(body['revised_completion_dates'], <dynamic>[
      '2026-12-09',
      '2026-12-18',
    ]);
    expect(body['financial_years'], <dynamic>[null]);
    expect(body.containsKey('project_id'), isFalse);
  });

  test('preserves division and section ids when provided', () {
    final Map<String, dynamic> body = buildProjectAddRequestBody(
      ProjectAddPayloadInput(
        projectName: 'x',
        planHeadNumber: '1',
        projectStatus: 'Open',
        projectTypeId: '1',
        railwayZone: 'SWR',
        sanctionedYear: '2015-16',
        sanctionedAmount: 1,
        sanctionedCommissioningDate: DateTime(2026, 1, 1),
        divisionId: '10',
        sectionId: '20',
        projectId: '99',
      ),
    );

    expect(body['division_id'], '10');
    expect(body['section_id'], '20');
    expect(body['project_id'], '99');
  });

  test('skips empty block and cost rows', () {
    final Map<String, dynamic> body = buildProjectAddRequestBody(
      ProjectAddPayloadInput(
        projectName: 'x',
        planHeadNumber: '1',
        projectStatus: 'Open',
        projectTypeId: '1',
        railwayZone: 'SWR',
        sanctionedYear: '2015-16',
        sanctionedAmount: 1,
        sanctionedCommissioningDate: DateTime(2026, 1, 1),
        blockSections: const <ProjectBlockSectionInput>[
          ProjectBlockSectionInput(),
        ],
        completionCosts: const <ProjectCompletionCostInput>[
          ProjectCompletionCostInput(),
        ],
      ),
    );

    expect(body['block_section_names'], isEmpty);
    expect(body['block_commissioning_dates'], <dynamic>[null]);
    expect(body['completion_dates'], <dynamic>[null]);
  });
}
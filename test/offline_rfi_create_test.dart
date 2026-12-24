import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/offline_rfi_create.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';

void main() {
  test('missing create lookup tells the user to download while online', () {
    expect(
      const OfflineCreateLookupMissing().toString(),
      'Download required data for offline field/site while you are online first.',
    );
  });

  test('pending work create shows as a local list row', () {
    final RfiListItem item = OfflineRfiCreate.listItemFromDraft(
      '{"list":{"rfiCategory":"WORK","projectName":"P1","contractName":"C1","structure":"S1","structureType":"Bridge"}}',
      'draft',
      'abcdef12-3456-7890-abcd-ef1234567890',
    );
    expect(item.id, isNull);
    expect(item.rfiId, 'Local · abcdef12');
    expect(item.rfiStatus, 'PENDING');
    expect(item.projectName, 'P1');
    expect(item.structureType, 'Bridge');
  });

  test('failed create stays retryable and is marked Failed', () {
    final RfiListItem item = OfflineRfiCreate.listItemFromDraft(
      '{"list":{"rfiCategory":"WORK","projectName":"P1"}}',
      'failed',
      'abcdef12-3456-7890-abcd-ef1234567890',
    );
    expect(item.rfiStatus, 'FAILED');
    expect(OfflineModules.openDraftStates.contains('failed'), isTrue);
  });

  test('activity cache key is unique per component and element', () {
    expect(
      OfflineRfiCreate.activitiesId(
        contractId: 'C1',
        structureType: 'Bridge',
        structureId: '9',
        componentName: 'Pier',
      ),
      isNot(
        OfflineRfiCreate.activitiesId(
          contractId: 'C1',
          structureType: 'Bridge',
          structureId: '9',
          componentName: 'Pier',
          elementName: 'Cap',
        ),
      ),
    );
  });
}

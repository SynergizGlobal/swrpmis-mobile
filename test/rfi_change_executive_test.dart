import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_assign_person_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';

void main() {
  group('RfiAssignPersonOption', () {
    test('maps web engineer-names row and label', () {
      final RfiAssignPersonOption option = RfiAssignPersonOption.fromJson(
        <String, dynamic>{
          'userId': 'PMIS_IT_001',
          'username': 'Nihal',
          'department': 'Consultancy',
        },
      );
      expect(option.userId, 'PMIS_IT_001');
      expect(option.username, 'Nihal');
      expect(option.department, 'Consultancy');
      expect(option.label, 'PMIS_IT_001 - Nihal');
    });

    test('ignores blank userId rows via equality on userId', () {
      final RfiAssignPersonOption blank = RfiAssignPersonOption.fromJson(
        <String, dynamic>{'username': 'Only Name'},
      );
      expect(blank.userId, isEmpty);
      expect(blank.label, 'Only Name');
    });
  });

  group('RfiListItem contractId', () {
    test('reads contractId and contract_id_fk', () {
      expect(
        RfiListItem.fromJson(<String, dynamic>{
          'contractId': 'P01EN01',
        }).contractId,
        'P01EN01',
      );
      expect(
        RfiListItem.fromJson(<String, dynamic>{
          'contract_id_fk': 'P01EN02',
        }).contractId,
        'P01EN02',
      );
      expect(
        RfiListItem.fromJson(<String, dynamic>{}).contractId,
        isEmpty,
      );
    });
  });

  test('assign message falls back when body empty', () {
    expect(
      rfiAssignClientPersonMessage(null),
      rfiAssignClientPersonDefaultMessage,
    );
    expect(rfiAssignClientPersonMessage('Assigned'), 'Assigned');
    expect(
      rfiAssignClientPersonMessage(<String, dynamic>{'message': 'OK'}),
      'OK',
    );
  });
}

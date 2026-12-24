import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/work_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_flow_provider.dart';

void main() {
  group('inspection dropdown options always contain the selected value', () {
    test('a Work RFI saved with "Nos" no longer crashes Step 2', () {
      final List<String> units = rfiInspectionUnitOptions('Number', 'Nos');
      expect(units.where((String u) => u == 'Nos'), hasLength(1));
    });

    test('units follow the Work RFI form for each type', () {
      expect(rfiInspectionUnitOptions('Area', 'Select U'), <String>[
        'Select U',
        ...workRfiUnitsFor('Area'),
      ]);
      expect(rfiInspectionUnitOptions('Weight', 'MT'), contains('MT'));
      expect(rfiInspectionUnitOptions('Percent', '%'), <String>[
        'Select U',
        '%',
      ]);
    });

    test('an unknown saved unit or type is kept once', () {
      expect(rfiInspectionUnitOptions('Number', 'nos'), contains('nos'));
      expect(
        rfiInspectionUnitOptions(
          'Number',
          'Select U',
        ).where((String u) => u == 'Select U'),
        hasLength(1),
      );
      expect(rfiInspectionTypeOptions('Cubic'), contains('Cubic'));
      expect(
        rfiInspectionTypeOptions('Area').where((String t) => t == 'Area'),
        hasLength(1),
      );
    });

    test('Tests in Site/Lab keeps an unexpected server value', () {
      expect(rfiInspectionTestOptions('NDT'), contains('NDT'));
      expect(rfiInspectionTestOptions('Visual'), hasLength(3));
    });

    test('Lab Test and Site Test both require a PDF test report', () {
      expect(rfiInspectionRequiresTestReport('Lab Test'), isTrue);
      expect(rfiInspectionRequiresTestReport('Site Test'), isTrue);
      expect(rfiInspectionRequiresTestReport('LAB_TEST'), isTrue);
      expect(rfiInspectionRequiresTestReport('SITE_TEST'), isTrue);
      expect(rfiInspectionRequiresTestReport('Visual'), isFalse);
      expect(rfiInspectionRequiresTestReport('Select'), isFalse);
    });

    test('ENGG may rely on server testReport without a local re-upload', () {
      expect(
        rfiInspectionHasTestReport(
          testInSiteLab: 'Lab Test',
          localTestReportPath: null,
          serverTestReportPath: r'D:\uploads\rfi\8131_lab.pdf',
        ),
        isTrue,
      );
      expect(
        rfiInspectionHasTestReport(
          testInSiteLab: 'LAB_TEST',
          localTestReportPath: '',
          serverTestReportPath: '',
        ),
        isFalse,
      );
      expect(
        rfiInspectionHasTestReport(
          testInSiteLab: 'Site Test',
          localTestReportPath: '/tmp/site.pdf',
          serverTestReportPath: '',
        ),
        isTrue,
      );
      expect(rfiInspectionHasTestReport(testInSiteLab: 'Visual'), isTrue);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/forms/form_menu_tree.dart';
import 'package:swr_pmis_mobile/src/core/navigation/module_catalog.dart';
import 'package:swr_pmis_mobile/src/features/update_forms/domain/entities/update_forms_tree.dart';
import 'package:swr_pmis_mobile/src/features/update_forms/domain/update_form_destination.dart';

void main() {
  test('update forms keep active mobile rows and sort each level', () {
    final UpdateFormsTree tree = UpdateFormsTree.fromApi(_sampleForms());
    final Set<String> names = _names(tree.forms);

    expect(names, isNot(contains('Modify Actuals')));
    expect(names, isNot(contains('Land Acquisition')));
    expect(names, isNot(contains('Land Acquisition process')));
    expect(names, isNot(contains('Add Land Details')));
    expect(names, isNot(contains('Closed Update')));
    expect(names, isNot(contains('Blank Mobile')));

    expect(
      tree.forms.map((FormMenuNode node) => node.formName),
      containsAll(<String>[
        'Projects',
        'Works',
        'Execution & Monitoring',
        'Design & Drawing',
        'Quality Inspections',
      ]),
    );

    final FormMenuNode quality = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Quality Inspections',
    );
    expect(quality.isExpandable, isTrue);
    expect(
      quality.children.map((FormMenuNode node) => node.formName),
      <String>['Inspection Checklist'],
    );

    final FormMenuNode works = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Works',
    );
    expect(works.children.map((FormMenuNode node) => node.formName), <String>[
      'Add Structure',
      'Update Structure',
    ]);

    final FormMenuNode execution = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Execution & Monitoring',
    );
    expect(
      execution.children.map((FormMenuNode node) => node.formName),
      isNot(contains('Modify Actuals')),
    );
    expect(
      execution.children.map((FormMenuNode node) => node.formName),
      <String>[
        'Structure P6 Updates',
        'New Activities Update',
        'Linear Update Form',
      ],
    );

    final FormMenuNode design = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Design & Drawing',
    );
    expect(design.webFormUrl, 'design');
    expect(design.children, isEmpty);

    final FormMenuNode projects = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Projects',
    );
    expect(projects.children.single.formName, 'Add Project');
    expect(projects.children.single.webFormUrl, 'project');
  });

  test(
    'Activity Register nests under Execution & Monitoring when API lists it as orphan',
    () {
      final UpdateFormsTree tree = UpdateFormsTree.fromApi(
        _executionWithActivityRegisterOrphan(),
      );
      expect(
        tree.forms.map((FormMenuNode node) => node.formName),
        isNot(contains('Activity Register')),
      );

      final FormMenuNode execution = tree.forms.single;
      expect(execution.formName, 'Execution & Monitoring');
      expect(execution.isExpandable, isTrue);
      expect(
        execution.children.map((FormMenuNode node) => node.formName),
        contains('Activity Register'),
      );

      final FormMenuNode activity = execution.children.firstWhere(
        (FormMenuNode node) => node.formName == 'Activity Register',
      );
      expect(activity.webFormUrl, 'activity-register');
      expect(updateFormRouteName(activity), 'forms-activity-register');
      expect(
        ModuleCatalog.byRouteName('forms-activity-register')?.routePath,
        '/module/activity-register',
      );
    },
  );

  test('leaf route matches an existing module or stays unset', () {
    final UpdateFormsTree tree = UpdateFormsTree.fromApi(_sampleForms());
    final FormMenuNode projects = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Projects',
    );
    final FormMenuNode works = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Works',
    );
    final FormMenuNode design = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Design & Drawing',
    );
    const FormMenuNode land = FormMenuNode(
      formId: '9',
      formName: 'Land Acquisition',
      webFormUrl: 'land-acquisition',
      mobileFormUrl: '',
      priority: 9,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(projects.children.single), 'works-projects');
    expect(updateFormRouteName(works.children.first), 'works-structures');
    expect(updateFormRouteName(works.children.last), 'forms-structure-form');
    expect(updateFormRouteName(design), 'forms-design');
    expect(updateFormRouteName(land), 'forms-land');

    final FormMenuNode execution = tree.forms.firstWhere(
      (FormMenuNode node) => node.formName == 'Execution & Monitoring',
    );
    final FormMenuNode p6 = execution.children.firstWhere(
      (FormMenuNode node) => node.formName == 'Structure P6 Updates',
    );
    expect(updateFormRouteName(p6), 'forms-p6');
  });


  test('Add Project and Add Structure route via webFormUrl aliases', () {
    const FormMenuNode addProject = FormMenuNode(
      formId: '11',
      formName: 'Add Project',
      webFormUrl: 'project',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode addProjectByName = FormMenuNode(
      formId: '11',
      formName: 'Add Project',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode addStructure = FormMenuNode(
      formId: '21',
      formName: 'Add Structure',
      webFormUrl: 'structure',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode updateStructure = FormMenuNode(
      formId: '22',
      formName: 'Update Structure',
      webFormUrl: 'structure-form',
      mobileFormUrl: '',
      priority: 2,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(addProject), 'works-projects');
    expect(updateFormRouteName(addProjectByName), 'works-projects');
    expect(updateFormRouteName(addStructure), 'works-structures');
    expect(updateFormRouteName(updateStructure), 'forms-structure-form');
    expect(
      ModuleCatalog.byRouteName('works-projects')?.routePath,
      '/module/projects',
    );
    expect(
      ModuleCatalog.byRouteName('works-structures')?.routePath,
      '/module/structures',
    );
    expect(
      ModuleCatalog.byRouteName('forms-structure-form')?.routePath,
      '/module/structure-form',
    );
  });

  test('Quality Inspections parent does not open hub route', () {
    final UpdateFormsTree tree = UpdateFormsTree.fromApi(_qualityInspectionForms());
    final FormMenuNode quality = tree.forms.single;

    expect(quality.formName, 'Quality Inspections');
    expect(quality.isExpandable, isTrue);
    expect(quality.webFormUrl, isEmpty);
    expect(
      quality.children.map((FormMenuNode node) => node.formName),
      <String>[
        'Material Receipts',
        'Quality Test Register',
        'NCR/Observations',
      ],
    );
    expect(updateFormRouteName(quality), isNull);

    const FormMenuNode leafByUrl = FormMenuNode(
      formId: '8',
      formName: 'Other label',
      webFormUrl: 'quality',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode leafByName = FormMenuNode(
      formId: '8',
      formName: 'Quality Inspections',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode leafSingular = FormMenuNode(
      formId: '8',
      formName: 'Quality Inspection',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(leafByUrl), isNull);
    expect(updateFormRouteName(leafByName), isNull);
    expect(updateFormRouteName(leafSingular), isNull);
  });

  test('Material Receipts under Quality Inspections routes to forms-quality', () {
    const FormMenuNode byUrl = FormMenuNode(
      formId: '1396',
      formName: 'Material Receipts',
      webFormUrl: 'materialreceipts',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byHyphenUrl = FormMenuNode(
      formId: '1396',
      formName: 'Other label',
      webFormUrl: 'material-receipts',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byName = FormMenuNode(
      formId: '1396',
      formName: 'Material Receipts',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(byUrl), 'forms-quality');
    expect(updateFormRouteName(byHyphenUrl), 'forms-quality');
    expect(updateFormRouteName(byName), 'forms-quality');
  });

  test('Quality Test Register under Quality Inspections routes', () {
    const FormMenuNode byCompactUrl = FormMenuNode(
      formId: '1398',
      formName: 'Other label',
      webFormUrl: 'qualitytestregister',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byHyphenUrl = FormMenuNode(
      formId: '1398',
      formName: 'Other label',
      webFormUrl: 'quality-test-register',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byName = FormMenuNode(
      formId: '1398',
      formName: 'Quality Test Register',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    // Live getUpdateForms leaf (formId 1398).
    const FormMenuNode liveApiLeaf = FormMenuNode(
      formId: '1398',
      formName: 'Quality Test Register',
      webFormUrl: 'qualitytestregister',
      mobileFormUrl: '',
      priority: 6,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(byCompactUrl), 'forms-quality-test-register');
    expect(updateFormRouteName(byHyphenUrl), 'forms-quality-test-register');
    expect(updateFormRouteName(byName), 'forms-quality-test-register');
    expect(updateFormRouteName(liveApiLeaf), 'forms-quality-test-register');
    expect(
      ModuleCatalog.byRouteName('forms-quality-test-register')?.id,
      'qualitytestregister',
    );
    expect(
      ModuleCatalog.routable.any(
        (AppModule module) => module.id == 'qualitytestregister',
      ),
      isTrue,
    );
  });

  test('Quality Test Master does not open Quality Test Register', () {
    const FormMenuNode byMasterName = FormMenuNode(
      formId: '1401',
      formName: 'Quality Test Master',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byMasterUrl = FormMenuNode(
      formId: '1401',
      formName: 'Other',
      webFormUrl: 'quality-test-master',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byMasterCompactUrl = FormMenuNode(
      formId: '1401',
      formName: 'Other',
      webFormUrl: 'qualitytestmaster',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(byMasterName), isNull);
    expect(updateFormRouteName(byMasterUrl), isNull);
    expect(updateFormRouteName(byMasterCompactUrl), isNull);
  });

  test('NCR / Observations under Quality Inspections routes', () {
    const FormMenuNode byCompactUrl = FormMenuNode(
      formId: '1400',
      formName: 'Other label',
      webFormUrl: 'ncrobservations',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byHyphenUrl = FormMenuNode(
      formId: '1400',
      formName: 'Other label',
      webFormUrl: 'ncr-observations',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );
    const FormMenuNode byName = FormMenuNode(
      formId: '1400',
      formName: 'NCR / Observations',
      webFormUrl: '',
      mobileFormUrl: '',
      priority: 1,
      children: <FormMenuNode>[],
    );

    expect(updateFormRouteName(byCompactUrl), 'forms-quality-ncr-observations');
    expect(updateFormRouteName(byHyphenUrl), 'forms-quality-ncr-observations');
    expect(updateFormRouteName(byName), 'forms-quality-ncr-observations');
    expect(
      ModuleCatalog.byRouteName('forms-quality-ncr-observations')?.id,
      'ncrobservations',
    );
    expect(
      ModuleCatalog.routable.any(
        (AppModule module) => module.id == 'ncrobservations',
      ),
      isTrue,
    );
  });
}

List<Map<String, dynamic>> _executionWithActivityRegisterOrphan() {
  return <Map<String, dynamic>>[
    _form(
      formId: 18,
      formName: 'Execution & Monitoring',
      webFormUrl: null,
      mobileFormUrl: null,
      priority: 4,
      displayInMobile: 'No',
      parentId: 18,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 42,
          formName: 'Structure P6 Updates',
          webFormUrl: 'structure-p6-updates',
          priority: 2,
          parentId: 18,
          parentName: 'Execution & Monitoring',
        ),
      ],
    ),
    _form(
      formId: 1406,
      formName: 'Activity Register',
      webFormUrl: 'activity-register',
      mobileFormUrl: null,
      priority: 6,
      displayInMobile: 'Yes',
      parentId: 18,
      formsSubMenu: null,
      formsSubMenuLevel2: <Map<String, dynamic>>[],
    ),
  ];
}

List<Map<String, dynamic>> _qualityInspectionForms() {
  return <Map<String, dynamic>>[
  // Live getUpdateForms Quality Inspections (formId 1394).
    _form(
      formId: 1394,
      formName: 'Quality Inspections',
      webFormUrl: null,
      mobileFormUrl: null,
      priority: 8,
      displayInMobile: 'Yes',
      parentId: 1394,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 1396,
          formName: 'Material Receipts',
          webFormUrl: 'materialreceipts',
          mobileFormUrl: null,
          priority: 1,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1397,
          formName: 'Quality Test Master',
          webFormUrl: 'quality-test-master',
          mobileFormUrl: null,
          priority: 2,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1399,
          formName: 'Structure Reference Master',
          webFormUrl: 'structure-reference-master',
          mobileFormUrl: null,
          priority: 3,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1402,
          formName: 'Test Generation Simulator',
          webFormUrl: 'test-generation-simulator',
          mobileFormUrl: null,
          priority: 4,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1403,
          formName: 'Quality Obligations',
          webFormUrl: 'quality-obligations',
          mobileFormUrl: null,
          priority: 5,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1398,
          formName: 'Quality Test Register',
          webFormUrl: 'qualitytestregister',
          mobileFormUrl: null,
          priority: 6,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
        _form(
          formId: 1400,
          formName: 'NCR/Observations',
          webFormUrl: 'ncr-observations',
          mobileFormUrl: null,
          priority: 7,
          displayInMobile: null,
          parentId: 1394,
          parentName: 'Quality Inspections',
        ),
      ],
    ),
  ];
}

Set<String> _names(List<FormMenuNode> nodes) {
  final Set<String> names = <String>{};
  for (final FormMenuNode node in nodes) {
    names.add(node.formName);
    names.addAll(_names(node.children));
  }
  return names;
}

List<Map<String, dynamic>> _sampleForms() {
  return <Map<String, dynamic>>[
    _form(
      formId: 1,
      formName: 'Projects',
      priority: 1,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 11,
          formName: 'Add Project',
          webFormUrl: 'project',
          priority: 1,
          parentId: 1,
          parentName: 'Projects',
        ),
      ],
    ),
    _form(
      formId: 2,
      formName: 'Works',
      priority: 2,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 22,
          formName: 'Update Structure',
          webFormUrl: 'structure-form',
          priority: 2,
          parentId: 2,
          parentName: 'Works',
        ),
        _form(
          formId: 21,
          formName: 'Add Structure',
          webFormUrl: 'structure',
          priority: 1,
          parentId: 2,
          parentName: 'Works',
        ),
      ],
    ),
    _form(
      formId: 3,
      formName: 'Contracts/Tenders',
      priority: 3,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 31,
          formName: 'Contract',
          webFormUrl: 'contract',
          priority: 1,
          parentId: 3,
          parentName: 'Contracts/Tenders',
        ),
        _form(
          formId: 32,
          formName: 'Contractor',
          webFormUrl: 'contractor',
          priority: 2,
          parentId: 3,
          parentName: 'Contracts/Tenders',
        ),
      ],
    ),
    _form(
      formId: 4,
      formName: 'Execution & Monitoring',
      priority: 4,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 41,
          formName: 'Modify Actuals',
          webFormUrl: 'modify-actuals',
          priority: 1,
          displayInMobile: 'No',
          parentId: 4,
          parentName: 'Execution & Monitoring',
        ),
        _form(
          formId: 44,
          formName: 'Linear Update Form',
          webFormUrl: 'linear-update-form',
          priority: 4,
          parentId: 4,
          parentName: 'Execution & Monitoring',
        ),
        _form(
          formId: 43,
          formName: 'New Activities Update',
          webFormUrl: 'new-activities-update',
          priority: 3,
          parentId: 4,
          parentName: 'Execution & Monitoring',
        ),
        _form(
          formId: 42,
          formName: 'Structure P6 Updates',
          webFormUrl: 'structure-p6-updates',
          priority: 2,
          parentId: 4,
          parentName: 'Execution & Monitoring',
        ),
      ],
    ),
    _form(
      formId: 5,
      formName: 'Design & Drawing',
      webFormUrl: 'design',
      priority: 5,
      formsSubMenu: <Map<String, dynamic>>[],
    ),
    _form(
      formId: 6,
      formName: 'Issues',
      webFormUrl: 'issues',
      priority: 6,
      displayInMobile: true,
      formsSubMenu: null,
    ),
    _form(
      formId: 7,
      formName: 'Utility Shifting',
      webFormUrl: 'utilityshifting',
      priority: 7,
      formsSubMenu: <Map<String, dynamic>>[],
    ),
    _form(
      formId: 8,
      formName: 'Quality Inspections',
      priority: 8,
      displayInMobile: 'No',
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 81,
          formName: 'Inspection Checklist',
          displayInMobile: 'Yes',
          parentId: 8,
          parentName: 'Quality Inspections',
        ),
      ],
    ),
    _form(
      formId: 9,
      formName: 'Land Acquisition',
      webFormUrl: 'land-acquisition',
      priority: 9,
      formsSubMenu: <Map<String, dynamic>>[
        _form(
          formId: 91,
          formName: 'Land Acquisition process',
          displayInMobile: 'No',
          parentId: 9,
          parentName: 'Land Acquisition',
        ),
        _form(
          formId: 92,
          formName: 'Add Land Details',
          displayInMobile: 'No',
          parentId: 9,
          parentName: 'Land Acquisition',
        ),
      ],
    ),
    _form(
      formId: 10,
      formName: 'Closed Update',
      priority: 0,
      statusId: 'Inactive',
      displayInMobile: 'Yes',
    ),
    _form(
      formId: 11,
      formName: 'Blank Mobile',
      priority: 0,
      displayInMobile: null,
    ),
  ];
}

Map<String, dynamic> _form({
  required int formId,
  required String formName,
  Object? webFormUrl = '',
  Object? mobileFormUrl = '',
  Object? priority,
  String statusId = 'Active',
  Object? displayInMobile = 'Yes',
  int? parentId,
  String? parentName,
  Object? formsSubMenu,
  Object? formsSubMenuLevel2,
}) {
  return <String, dynamic>{
    'formId': formId,
    'formName': formName,
    'webFormUrl': webFormUrl,
    'mobileFormUrl': mobileFormUrl,
    'priority': priority,
    'statusId': statusId,
    'parentId': parentId,
    'parentName': parentName,
    'displayInMobile': displayInMobile,
    'formsSubMenu': formsSubMenu,
    'formsSubMenuLevel2': formsSubMenuLevel2,
  };
}

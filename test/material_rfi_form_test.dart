import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/material_rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/material_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/material_rfi_form_page.dart';

class _FakeMaterialRfiRemoteDataSource extends MaterialRfiRemoteDataSource {
  _FakeMaterialRfiRemoteDataSource({
    this.types = const <MaterialRfiOption>[
      MaterialRfiOption(id: 'Spot RFI', label: 'Spot RFI'),
      MaterialRfiOption(id: 'Regular RFI', label: 'Regular RFI'),
    ],
    this.throwOnBootstrap = false,
  }) : super(Dio());

  final List<MaterialRfiOption> types;
  final bool throwOnBootstrap;

  @override
  Future<List<MaterialRfiOption>> fetchProjects() async {
    if (throwOnBootstrap) {
      throw Exception('projects failed');
    }
    return const <MaterialRfiOption>[
      MaterialRfiOption(id: 'P01', label: 'Project One'),
    ];
  }

  @override
  Future<List<MaterialRfiOption>> fetchInspectionItems() async {
    if (throwOnBootstrap) {
      throw Exception('items failed');
    }
    return const <MaterialRfiOption>[
      MaterialRfiOption(id: '12', label: 'Rails'),
    ];
  }

  @override
  Future<List<MaterialRfiOption>> fetchInspectionTypes() async {
    if (throwOnBootstrap) {
      throw Exception('types failed');
    }
    return types;
  }

  @override
  Future<List<MaterialRfiOption>> fetchContracts(String projectId) async =>
      const <MaterialRfiOption>[];

  @override
  Future<List<MaterialRfiMaterial>> fetchMaterials(int itemId) async =>
      const <MaterialRfiMaterial>[];

  @override
  Future<List<MaterialRfiOption>> fetchRepresentatives(
    String contractId,
  ) async => const <MaterialRfiOption>[];

  @override
  Future<List<MaterialRfiOption>> fetchDescriptions(int materialId) async =>
      const <MaterialRfiOption>[];

  @override
  Future<List<MaterialRfiOption>> fetchEnclosures(
    List<String> rfiDescriptionLabels,
  ) async => const <MaterialRfiOption>[];
}

Widget _app(Widget home, {_FakeMaterialRfiRemoteDataSource? source}) {
  return ProviderScope(
    overrides: <Override>[
      materialRfiRemoteDataSourceProvider.overrideWithValue(
        source ?? _FakeMaterialRfiRemoteDataSource(),
      ),
    ],
    child: MaterialApp(theme: AppTheme.light, home: home),
  );
}

void main() {
  group('material RFI parsers', () {
    test('drops empty/duplicate ids and unwraps nested lists', () {
      expect(
        parseMaterialRfiProjects(<String, dynamic>{
          'data': <dynamic>[
            <String, dynamic>{'projectId': '', 'projectName': 'Bad'},
            <String, dynamic>{'projectId': 'P01', 'projectName': 'One'},
            <String, dynamic>{'projectId': 'P01', 'projectName': 'Dup'},
            <String, dynamic>{'projectId': 'P02', 'projectName': 'Two'},
          ],
        }).map((MaterialRfiOption o) => o.id),
        <String>['P01', 'P02'],
      );

      expect(
        parseMaterialRfiInspectionItems(<dynamic>[
          <String, dynamic>{'itemId': null, 'itemName': 'Missing'},
          <String, dynamic>{'itemId': 4, 'itemName': 'Sleepers'},
          <String, dynamic>{'itemId': 4, 'itemName': 'Dup'},
        ]).map((MaterialRfiOption o) => o.id),
        <String>['4'],
      );

      expect(
        parseMaterialRfiInspectionTypes(<dynamic>[
          <String, dynamic>{'type': null},
          <String, dynamic>{'type': ''},
          <String, dynamic>{'type': 'Spot RFI'},
          <String, dynamic>{'type': 'Spot RFI'},
          <String, dynamic>{'type': 'Regular RFI'},
        ]).map((MaterialRfiOption o) => o.id),
        <String>['Spot RFI', 'Regular RFI'],
      );
    });

    test(
      'normalizeMaterialRfiType keeps Regular/Spot and clears legacy types',
      () {
        expect(normalizeMaterialRfiType('Regular RFI'), 'Regular RFI');
        expect(normalizeMaterialRfiType(' spot rfi '), 'Spot RFI');
        for (final String? stale in <String?>[
          'Routine',
          'Audit',
          'Reinspection',
          '',
          null,
        ]) {
          expect(normalizeMaterialRfiType(stale), '');
        }
      },
    );

    test('empty seed values would otherwise crash DropdownButtonFormField', () {
      final List<MaterialRfiOption> types = parseMaterialRfiInspectionTypes(
        <dynamic>[
          <String, dynamic>{'type': null},
          <String, dynamic>{'type': ''},
          <String, dynamic>{'type': null},
        ],
      );
      expect(types, isEmpty);
      const String selected = '';
      final bool hasValue =
          selected.isNotEmpty &&
          types.any((MaterialRfiOption o) => o.id == selected);
      expect(hasValue, isFalse);
    });
  });

  group('buildMaterialRfiCreatePayload', () {
    test('matches exact web create payload schema', () {
      final Map<String, dynamic> payload = buildMaterialRfiCreatePayload(
        projectId: 'P01',
        contractId: 'P01EN02',
        itemId: '5',
        batchNo: ' 1 ',
        location: '',
        typeOfRfi: 'Spot RFI',
        contractorRepresentative: 'PMIS_CO_003',
        description: ' test ',
        submissionDate: DateTime(2026, 12, 9),
        inspectionDate: DateTime(2026, 12, 9),
        inspectionTime: '23:06',
        materials: const <MaterialRfiQuantityRow>[
          MaterialRfiQuantityRow(
            materialId: 5,
            materialName: 'Prestressing Steel',
            quantity: '2',
          ),
        ],
        rfiDescriptions: const <String>['211'],
        enclosures: const <String>['39'],
      );

      expect(payload, <String, dynamic>{
        'project': 'P01',
        'contract': 'P01EN02',
        'item': '5',
        'batchNo': '1',
        'location': '',
        'action': 'Create',
        'typeOfRfi': 'Spot RFI',
        'inspectionDate': '2026-12-09',
        'inspectionTime': '23:06',
        'contractorRepresentative': 'PMIS_CO_003',
        'description': 'test',
        'dateOfSubmission': '2026-12-09',
        'dateOfInspection': '2026-12-09',
        'timeOfInspection': '23:06',
        'materials': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': '5',
            'materialName': 'Prestressing Steel',
            'quantity': '2',
            'unit': '',
          },
        ],
        'materialIds': <String>['5'],
        'rfiDescriptions': <String>['211'],
        'enclosures': <String>['39'],
      });

      // Ensure legacy mobile keys that caused 400 JSON parse errors are absent.
      expect(payload.containsKey('projectId'), isFalse);
      expect(payload.containsKey('contractId'), isFalse);
      expect(payload.containsKey('itemId'), isFalse);
      expect(payload.containsKey('batchLotNo'), isFalse);
      expect(payload.containsKey('representativeId'), isFalse);
      expect(payload.containsKey('rfiDescriptionList'), isFalse);
      expect(payload.containsKey('enclosuresList'), isFalse);
      final Map<String, dynamic> firstMat =
          (payload['materials'] as List<dynamic>).first as Map<String, dynamic>;
      expect(firstMat.containsKey('materialId'), isFalse);
      expect(firstMat.containsKey('inspectionQty'), isFalse);
    });

    test(
      'formats single-digit month/day as yyyy-MM-dd and preserves multiple materials with units',
      () {
        final Map<String, dynamic> payload = buildMaterialRfiCreatePayload(
          projectId: 'P02',
          contractId: 'P02EN01',
          itemId: '12',
          batchNo: 'B-9',
          location: 'Ch 10+200',
          typeOfRfi: 'Regular RFI',
          contractorRepresentative: 'PMIS_CO_007',
          description: 'Multi material check',
          submissionDate: DateTime(2026, 4, 5),
          inspectionDate: DateTime(2026, 4, 7),
          inspectionTime: '09:30',
          materials: const <MaterialRfiQuantityRow>[
            MaterialRfiQuantityRow(
              materialId: 5,
              materialName: 'Prestressing Steel',
              quantity: '2',
              unit: 'MT',
            ),
            MaterialRfiQuantityRow(
              materialId: 8,
              materialName: 'Cement',
              quantity: '50',
            ),
          ],
          rfiDescriptions: const <String>['211', '212'],
          enclosures: const <String>['39', '40'],
        );

        expect(payload['dateOfSubmission'], '2026-04-05');
        expect(payload['dateOfInspection'], '2026-04-07');
        expect(payload['inspectionDate'], '2026-04-07');
        expect(payload['inspectionTime'], '09:30');
        expect(payload['timeOfInspection'], '09:30');
        expect(payload['materialIds'], <String>['5', '8']);
        expect(payload['materials'], <Map<String, dynamic>>[
          <String, dynamic>{
            'id': '5',
            'materialName': 'Prestressing Steel',
            'quantity': '2',
            'unit': 'MT',
          },
          <String, dynamic>{
            'id': '8',
            'materialName': 'Cement',
            'quantity': '50',
            'unit': '',
          },
        ]);
        expect(payload['rfiDescriptions'], <String>['211', '212']);
        expect(payload['enclosures'], <String>['39', '40']);
      },
    );
  });

  group('MaterialRfiFormPage add', () {
    testWidgets('shows create form after seed load', (
      WidgetTester tester,
    ) async {
      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final void Function(FlutterErrorDetails)? previous = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        errors.add(details);
        previous?.call(details);
      };
      addTearDown(() => FlutterError.onError = previous);

      await tester.binding.setSurfaceSize(const Size(392, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_app(const MaterialRfiFormPage()));
      await tester.pump(); // post-frame bootstrap scheduled
      await tester.pump(); // bootstrap futures complete

      expect(find.text('Material RFI'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsWidgets);
      expect(find.text('Create'), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        errors.where(
          (FlutterErrorDetails e) =>
              e.exceptionAsString().contains('DropdownButton') ||
              e.exceptionAsString().contains('Duplicate keys'),
        ),
        isEmpty,
      );
    });

    testWidgets('shows retry when seed APIs fail', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(392, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _app(
          const MaterialRfiFormPage(),
          source: _FakeMaterialRfiRemoteDataSource(throwOnBootstrap: true),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('failed'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    });

    testWidgets('survives empty-id seed noise without blanking', (
      WidgetTester tester,
    ) async {
      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final void Function(FlutterErrorDetails)? previous = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        errors.add(details);
        previous?.call(details);
      };
      addTearDown(() => FlutterError.onError = previous);

      await tester.binding.setSurfaceSize(const Size(392, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Simulate what an unfiltered parser used to feed the dropdowns.
      await tester.pumpWidget(
        _app(
          const MaterialRfiFormPage(),
          source: _FakeMaterialRfiRemoteDataSource(
            types: const <MaterialRfiOption>[
              MaterialRfiOption(id: '', label: 'Bad A'),
              MaterialRfiOption(id: '', label: 'Bad B'),
              MaterialRfiOption(id: 'Spot RFI', label: 'Spot RFI'),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(DropdownButtonFormField<String>), findsWidgets);
      expect(find.text('Create'), findsWidgets);
      expect(
        errors.where(
          (FlutterErrorDetails e) =>
              e.exceptionAsString().contains('DropdownButton') ||
              e.exceptionAsString().contains('Duplicate keys'),
        ),
        isEmpty,
      );
    });
  });
}

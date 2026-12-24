import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_reads.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/material_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/quality_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_list_kind.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/work_rfi_form.dart';
import 'package:uuid/uuid.dart';

/// Shown when create is opened offline and that lookup was never downloaded.
class OfflineCreateLookupMissing implements Exception {
  const OfflineCreateLookupMissing();

  static const String message =
      'Download required data for offline field/site while you are online first.';

  @override
  String toString() => message;
}

typedef OfflineCacheRow = ({String module, String serverId, String json});

/// Cache keys and local-draft helpers for offline RFI create.
class OfflineRfiCreate {
  static const String projectsId = 'projects';
  static const String itemsId = 'items';
  static const String typesId = 'types';
  static const String descriptionsId = 'descriptions';

  static String contractsId(String projectId) => 'contracts|$projectId';

  static String structureTypesId(String contractId) => 'types|$contractId';

  static String structuresId(String contractId, String structureType) =>
      'structures|$contractId|$structureType';

  static String componentsId(
    String contractId,
    String structureType,
    String structureId,
  ) => 'components|$contractId|$structureType|$structureId';

  static String elementsId(
    String contractId,
    String structureType,
    String structureId,
    String componentId,
  ) => 'elements|$contractId|$structureType|$structureId|$componentId';

  /// One cached activities list per component, or per component+element pair.
  /// shortcut: multi-select unions those lists; upgrade if the live Lists API
  /// returns a different set for the combined POST.
  static String activitiesId({
    required String contractId,
    required String structureType,
    required String structureId,
    required String componentName,
    String elementName = '',
  }) =>
      'activities|$contractId|$structureType|$structureId|$componentName|$elementName';

  static String workDescriptionsId(String activityName) =>
      'descriptions|$activityName';

  static String enclosuresId(String descriptionLabel) =>
      'enclosures|$descriptionLabel';

  static String representativesId(String contractId) => 'reps|$contractId';

  static String layersId(String structureType) => 'layers|$structureType';

  static String materialsId(int itemId) => 'materials|$itemId';

  static String materialDescriptionsId(int materialId) =>
      'descriptions|$materialId';

  static bool isLocalCreate(String module) {
    return module == OfflineModules.draftWorkCreate ||
        module == OfflineModules.draftMaterialCreate ||
        module == OfflineModules.draftQualityCreate;
  }

  static String createPath(String module) {
    return switch (module) {
      OfflineModules.draftWorkCreate => ApiConstants.workRfiCreatePath,
      OfflineModules.draftMaterialCreate => ApiConstants.materialRfiCreatePath,
      OfflineModules.draftQualityCreate => ApiConstants.qualityRfiCreatePath,
      _ => throw StateError('Unknown create draft.'),
    };
  }

  static String draftModule(RfiListKind kind) {
    return switch (kind) {
      RfiListKind.work => OfflineModules.draftWorkCreate,
      RfiListKind.material => OfflineModules.draftMaterialCreate,
      RfiListKind.quality => OfflineModules.draftQualityCreate,
    };
  }

  static Future<List<OfflineCacheRow>> download(Dio dio) async {
    final List<OfflineCacheRow> rows = <OfflineCacheRow>[];
    await _downloadWork(dio, rows);
    await _downloadMaterial(dio, rows);
    await _downloadQuality(dio, rows);
    return rows;
  }

  static Future<String> saveDraft({
    required OfflineRead read,
    required String module,
    required Map<String, dynamic> body,
    required Map<String, dynamic> list,
  }) async {
    final String userId =
        read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      throw StateError('Not signed in.');
    }
    final OfflineStore store = await read(offlineStoreProvider.future);
    final String clientUuid = const Uuid().v4();
    await store.upsertDraft(
      clientUuid: clientUuid,
      userId: userId,
      module: module,
      serverRfiId: clientUuid,
      payloadJson: jsonEncode(<String, dynamic>{
        'body': body,
        'list': list,
        'rfiCategory': list['rfiCategory'] ?? '',
      }),
      state: 'draft',
    );
    read(draftsRevisionProvider.notifier).state++;
    return clientUuid;
  }

  static Future<List<RfiListItem>> pendingListItems(
    OfflineRead read,
    RfiListKind kind,
  ) async {
    final String userId =
        read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      return const <RfiListItem>[];
    }
    final OfflineStore store = await read(offlineStoreProvider.future);
    final String module = draftModule(kind);
    final List<RfiListItem> items = <RfiListItem>[];
    for (final draft in await store.openDrafts(userId)) {
      if (draft.module != module) {
        continue;
      }
      items.add(
        listItemFromDraft(draft.payloadJson, draft.state, draft.clientUuid),
      );
    }
    return items;
  }

  static RfiListItem listItemFromDraft(
    String payloadJson,
    String state,
    String clientUuid,
  ) {
    final Map<String, dynamic> payload = _object(payloadJson);
    final Map<String, dynamic> list = payload['list'] is Map
        ? Map<String, dynamic>.from(payload['list'] as Map)
        : <String, dynamic>{};
    final String shortId = clientUuid.length <= 8
        ? clientUuid
        : clientUuid.substring(0, 8);
    return RfiListItem(
      id: null,
      rfiId: _text(list['rfiId']).isEmpty
          ? 'Local · $shortId'
          : _text(list['rfiId']),
      rfiCategory: _text(list['rfiCategory']),
      projectName: _text(list['projectName']),
      item: _text(list['item']),
      material: _text(list['material']),
      location: _text(list['location']),
      batchLotNo: _text(list['batchLotNo']),
      structure: _text(list['structure']),
      structureType: _text(list['structureType']),
      element: _text(list['element']),
      nameOfRepresentative: _text(list['nameOfRepresentative']),
      assignedPersonClient: '',
      contractName: _text(list['contractName']),
      contractId: _text(list['contractId']),
      dateOfSubmission: _text(list['dateOfSubmission']),
      dateOfInspection: _text(list['dateOfInspection']),
      timeOfInspection: _text(list['timeOfInspection']),
      contractorSubmittedOn: '',
      rfiStatus: state == 'failed' ? 'FAILED' : 'PENDING',
      rfiDescription: _text(list['rfiDescription']),
    );
  }

  static Future<List<WorkRfiOption>> workProjects(OfflineRead read) async {
    return parseWorkRfiProjectNames(
      await _required(read, OfflineModules.rfiCreateWork, projectsId),
    );
  }

  static Future<List<WorkRfiContractOption>> workContracts(
    OfflineRead read,
    String projectId,
  ) async {
    return parseWorkRfiContractNames(
      await _required(
        read,
        OfflineModules.rfiCreateWork,
        contractsId(projectId),
      ),
      projectId: projectId,
    );
  }

  static Future<List<WorkRfiOption>> workStructureTypes(
    OfflineRead read,
    String contractId,
  ) async {
    return parseWorkRfiStructureTypes(
      await _required(
        read,
        OfflineModules.rfiCreateWork,
        structureTypesId(contractId),
      ),
    );
  }

  static Future<List<WorkRfiOption>> workStructures(
    OfflineRead read, {
    required String contractId,
    required String structureType,
  }) async {
    return parseWorkRfiStructures(
      await _required(
        read,
        OfflineModules.rfiCreateWork,
        structuresId(contractId, structureType),
      ),
    );
  }

  static Future<List<WorkRfiOption>> workComponents(
    OfflineRead read, {
    required String contractId,
    required String structureId,
    required String structureType,
  }) async {
    return parseWorkRfiComponents(
      await _required(
        read,
        OfflineModules.rfiCreateWork,
        componentsId(contractId, structureType, structureId),
      ),
    );
  }

  static Future<List<WorkRfiElementOption>> workElements(
    OfflineRead read, {
    required String contractId,
    required String structureId,
    required String structureType,
    required List<WorkRfiOption> components,
  }) async {
    final List<WorkRfiElementOption> merged = <WorkRfiElementOption>[];
    final Set<String> seen = <String>{};
    for (final WorkRfiOption component in components) {
      final List<WorkRfiElementOption> batch = parseWorkRfiElements(
        await _required(
          read,
          OfflineModules.rfiCreateWork,
          elementsId(contractId, structureType, structureId, component.id),
        ),
        componentName: component.label,
        componentId: component.id,
      );
      for (final WorkRfiElementOption option in batch) {
        final String key = '${option.componentName}::${option.id}';
        if (option.id.isEmpty || !seen.add(key)) {
          continue;
        }
        merged.add(option);
      }
    }
    return merged;
  }

  static Future<List<WorkRfiActivityOption>> workActivities(
    OfflineRead read, {
    required String contractId,
    required String structureId,
    required String structureType,
    required List<WorkRfiComponentElementSelection> selections,
  }) async {
    final List<WorkRfiActivityOption> merged = <WorkRfiActivityOption>[];
    final Set<String> seen = <String>{};
    for (final WorkRfiComponentElementSelection row in selections) {
      final List<WorkRfiActivityOption> batch = parseWorkRfiActivityOptions(
        await _required(
          read,
          OfflineModules.rfiCreateWork,
          activitiesId(
            contractId: contractId,
            structureType: structureType,
            structureId: structureId,
            componentName: row.componentName,
            elementName: row.elementName ?? '',
          ),
        ),
      );
      for (final WorkRfiActivityOption option in batch) {
        if (!seen.add(option.pairKey)) {
          continue;
        }
        merged.add(option);
      }
    }
    return merged;
  }

  static Future<List<WorkRfiOption>> workDescriptions(
    OfflineRead read,
    List<String> activityNames,
  ) async {
    final List<WorkRfiOption> merged = <WorkRfiOption>[];
    final Set<String> seen = <String>{};
    for (final String name in activityNames) {
      final String trimmed = name.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      for (final WorkRfiOption option in parseWorkRfiDescriptions(
        await _required(
          read,
          OfflineModules.rfiCreateWork,
          workDescriptionsId(trimmed),
        ),
      )) {
        if (seen.add(option.id)) {
          merged.add(option);
        }
      }
    }
    return merged;
  }

  static Future<List<WorkRfiOption>> workEnclosures(
    OfflineRead read,
    List<String> labels,
  ) async {
    return _mergeWorkOptions(
      read,
      OfflineModules.rfiCreateWork,
      labels,
      enclosuresId,
      parseWorkRfiEnclosures,
    );
  }

  static Future<List<WorkRfiOption>> workRepresentatives(
    OfflineRead read,
    String contractId,
  ) async {
    return parseWorkRfiRepresentatives(
      await _required(
        read,
        OfflineModules.rfiCreateWork,
        representativesId(contractId),
      ),
    );
  }

  static Future<WorkRfiLayerRange?> workLayerRange(
    OfflineRead read,
    String structureType,
  ) async {
    final Object? data = await _optional(
      read,
      OfflineModules.rfiCreateWork,
      layersId(structureType),
    );
    if (data == null) {
      return null;
    }
    return parseWorkRfiLayerRange(data);
  }

  static Future<List<MaterialRfiOption>> materialProjects(
    OfflineRead read,
  ) async {
    return parseMaterialRfiProjects(
      await _required(read, OfflineModules.rfiCreateMaterial, projectsId),
    );
  }

  static Future<List<MaterialRfiOption>> materialContracts(
    OfflineRead read,
    String projectId,
  ) async {
    return parseMaterialRfiContracts(
      await _required(
        read,
        OfflineModules.rfiCreateMaterial,
        contractsId(projectId),
      ),
    );
  }

  static Future<List<MaterialRfiOption>> materialItems(OfflineRead read) async {
    return parseMaterialRfiInspectionItems(
      await _required(read, OfflineModules.rfiCreateMaterial, itemsId),
    );
  }

  static Future<List<MaterialRfiMaterial>> materialMaterials(
    OfflineRead read,
    int itemId,
  ) async {
    return parseMaterialRfiMaterials(
      await _required(
        read,
        OfflineModules.rfiCreateMaterial,
        materialsId(itemId),
      ),
    );
  }

  static Future<List<MaterialRfiOption>> materialRepresentatives(
    OfflineRead read,
    String contractId,
  ) async {
    return parseMaterialRfiRepresentatives(
      await _required(
        read,
        OfflineModules.rfiCreateMaterial,
        representativesId(contractId),
      ),
    );
  }

  static Future<List<MaterialRfiOption>> materialDescriptions(
    OfflineRead read,
    int materialId,
  ) async {
    return parseMaterialRfiDescriptions(
      await _required(
        read,
        OfflineModules.rfiCreateMaterial,
        materialDescriptionsId(materialId),
      ),
    );
  }

  static Future<List<MaterialRfiOption>> materialEnclosures(
    OfflineRead read,
    List<String> labels,
  ) async {
    return _mergeMaterialOptions(read, labels);
  }

  static Future<List<QualityRfiOption>> qualityProjects(
    OfflineRead read,
  ) async {
    return parseQualityRfiProjects(
      await _required(read, OfflineModules.rfiCreateQuality, projectsId),
    );
  }

  static Future<List<QualityRfiOption>> qualityContracts(
    OfflineRead read,
    String projectId,
  ) async {
    return parseQualityRfiContracts(
      await _required(
        read,
        OfflineModules.rfiCreateQuality,
        contractsId(projectId),
      ),
    );
  }

  static Future<List<QualityRfiOption>> qualityStructureTypes(
    OfflineRead read,
    String contractId,
  ) async {
    return parseQualityRfiStructureTypes(
      await _required(
        read,
        OfflineModules.rfiCreateQuality,
        structureTypesId(contractId),
      ),
    );
  }

  static Future<List<QualityRfiOption>> qualityStructures(
    OfflineRead read, {
    required String contractId,
    required String structureType,
  }) async {
    return parseQualityRfiStructures(
      await _required(
        read,
        OfflineModules.rfiCreateQuality,
        structuresId(contractId, structureType),
      ),
    );
  }

  static Future<List<QualityRfiOption>> qualityRepresentatives(
    OfflineRead read,
    String contractId,
  ) async {
    return parseQualityRfiRepresentatives(
      await _required(
        read,
        OfflineModules.rfiCreateQuality,
        representativesId(contractId),
      ),
    );
  }

  static Future<List<QualityRfiOption>> qualityDescriptions(
    OfflineRead read,
  ) async {
    return parseQualityRfiDescriptions(
      await _required(read, OfflineModules.rfiCreateQuality, descriptionsId),
    );
  }

  static Future<List<QualityRfiOption>> qualityEnclosures(
    OfflineRead read,
    List<String> labels,
  ) async {
    final List<QualityRfiOption> merged = <QualityRfiOption>[];
    final Set<String> seen = <String>{};
    for (final String label in labels) {
      final String trimmed = label.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      for (final QualityRfiOption option in parseQualityRfiEnclosures(
        await _required(
          read,
          OfflineModules.rfiCreateQuality,
          enclosuresId(trimmed),
        ),
      )) {
        if (seen.add(option.id)) {
          merged.add(option);
        }
      }
    }
    return merged;
  }

  static Future<void> _downloadWork(Dio dio, List<OfflineCacheRow> rows) async {
    final dynamic projectsRaw = await _get(
      dio,
      ApiConstants.materialRfiProjectsPath,
      query: <String, dynamic>{'category': 'WORK'},
    );
    rows.add(_row(OfflineModules.rfiCreateWork, projectsId, projectsRaw));
    final List<WorkRfiOption> projects = parseWorkRfiProjectNames(projectsRaw);
    final Set<String> activityNames = <String>{};
    final Set<String> layerTypes = <String>{};
    for (final WorkRfiOption project in projects) {
      final dynamic contractsRaw = await _get(
        dio,
        ApiConstants.materialRfiContractsPath,
        query: <String, dynamic>{'category': 'WORK', 'projectId': project.id},
      );
      rows.add(
        _row(
          OfflineModules.rfiCreateWork,
          contractsId(project.id),
          contractsRaw,
        ),
      );
      final List<WorkRfiContractOption> contracts = parseWorkRfiContractNames(
        contractsRaw,
        projectId: project.id,
      );
      for (final WorkRfiContractOption contract in contracts) {
        rows.add(
          _row(
            OfflineModules.rfiCreateWork,
            representativesId(contract.id),
            await _get(
              dio,
              ApiConstants.workRepresentativesPath,
              query: <String, dynamic>{'contractId': contract.id},
            ),
          ),
        );
        final dynamic typesRaw = await _post(
          dio,
          ApiConstants.structureTypesInActivitiesPath,
          <String, dynamic>{'contract_id_fk': contract.id},
        );
        rows.add(
          _row(
            OfflineModules.rfiCreateWork,
            structureTypesId(contract.id),
            typesRaw,
          ),
        );
        for (final WorkRfiOption type in parseWorkRfiStructureTypes(typesRaw)) {
          if (workRfiShowsLayer(type.id) || workRfiShowsLayer(type.label)) {
            layerTypes.add(type.id);
          }
          if (workRfiIsEarthworkOrBlanketing(type.id) ||
              workRfiIsEarthworkOrBlanketing(type.label)) {
            activityNames.add(type.label.trim().isEmpty ? type.id : type.label);
          }
          final dynamic structuresRaw = await _post(
            dio,
            ApiConstants.activitiesUpdateStructuresPath,
            <String, dynamic>{
              'contract_id_fk': contract.id,
              'structure_type_fk': type.id,
            },
          );
          rows.add(
            _row(
              OfflineModules.rfiCreateWork,
              structuresId(contract.id, type.id),
              structuresRaw,
            ),
          );
          for (final WorkRfiOption structure in parseWorkRfiStructures(
            structuresRaw,
          )) {
            final dynamic componentsRaw = await _get(
              dio,
              ApiConstants.workRfiComponentsListPath,
              query: <String, dynamic>{
                'contractId': contract.id,
                'structureTypeId': type.id,
                'structureId': structure.id,
              },
            );
            rows.add(
              _row(
                OfflineModules.rfiCreateWork,
                componentsId(contract.id, type.id, structure.id),
                componentsRaw,
              ),
            );
            for (final WorkRfiOption component in parseWorkRfiComponents(
              componentsRaw,
            )) {
              final dynamic elementsRaw = await _post(
                dio,
                ApiConstants.activitiesUpdateComponentIdsPath,
                <String, dynamic>{
                  'contract_id_fk': contract.id,
                  'strip_chart_structure_id_fk': structure.id,
                  'strip_chart_component': component.label,
                  'structure_type_fk': type.id,
                },
              );
              rows.add(
                _row(
                  OfflineModules.rfiCreateWork,
                  elementsId(contract.id, type.id, structure.id, component.id),
                  elementsRaw,
                ),
              );
              final String componentName = component.label.trim().isEmpty
                  ? component.id
                  : component.label.trim();
              await _storeActivities(
                dio,
                rows,
                activityNames,
                contractId: contract.id,
                structureType: type.id,
                structureId: structure.id,
                componentName: componentName,
              );
              for (final WorkRfiElementOption element in parseWorkRfiElements(
                elementsRaw,
                componentName: component.label,
                componentId: component.id,
              )) {
                final String elementName = element.label.trim().isEmpty
                    ? element.id
                    : element.label.trim();
                await _storeActivities(
                  dio,
                  rows,
                  activityNames,
                  contractId: contract.id,
                  structureType: type.id,
                  structureId: structure.id,
                  componentName: componentName,
                  elementName: elementName,
                );
              }
            }
          }
        }
      }
    }
    for (final String structureType in layerTypes) {
      try {
        rows.add(
          _row(
            OfflineModules.rfiCreateWork,
            layersId(structureType),
            await _get(
              dio,
              ApiConstants.rfiLayerRangePath,
              query: <String, dynamic>{'structure_type': structureType},
            ),
          ),
        );
      } on Object {
        // Form already falls back to the default Layer 1…N range.
      }
    }
    final Set<String> descriptionLabels = <String>{};
    for (final String name in activityNames) {
      if (name.trim().isEmpty) {
        continue;
      }
      final dynamic descriptionsRaw = await _get(
        dio,
        ApiConstants.rfiTypeDescriptionsPath,
        query: <String, dynamic>{
          'activity': <String>[name],
          'rfitype': 'WORK',
        },
      );
      rows.add(
        _row(
          OfflineModules.rfiCreateWork,
          workDescriptionsId(name),
          descriptionsRaw,
        ),
      );
      for (final WorkRfiOption option in parseWorkRfiDescriptions(
        descriptionsRaw,
      )) {
        if (option.label.trim().isNotEmpty) {
          descriptionLabels.add(option.label.trim());
        }
      }
    }
    await _storeWorkEnclosures(dio, rows, descriptionLabels);
  }

  static Future<void> _storeActivities(
    Dio dio,
    List<OfflineCacheRow> rows,
    Set<String> activityNames, {
    required String contractId,
    required String structureType,
    required String structureId,
    required String componentName,
    String elementName = '',
  }) async {
    final int? structureIdNum = int.tryParse(structureId.trim());
    final dynamic raw = await _post(
      dio,
      ApiConstants.workRfiActivitiesListsPath,
      <String, dynamic>{
        'contractId': contractId,
        'structureId': structureIdNum ?? structureId,
        'structureTypeId': structureType,
        'componentElementSelections': <Map<String, dynamic>>[
          <String, dynamic>{
            'componentName': componentName,
            'elementName': elementName.isEmpty ? null : elementName,
          },
        ],
      },
    );
    rows.add(
      _row(
        OfflineModules.rfiCreateWork,
        activitiesId(
          contractId: contractId,
          structureType: structureType,
          structureId: structureId,
          componentName: componentName,
          elementName: elementName,
        ),
        raw,
      ),
    );
    for (final WorkRfiActivityOption option in parseWorkRfiActivityOptions(
      raw,
    )) {
      if (option.label.trim().isNotEmpty) {
        activityNames.add(option.label.trim());
      }
    }
  }

  static Future<void> _storeWorkEnclosures(
    Dio dio,
    List<OfflineCacheRow> rows,
    Set<String> labels,
  ) async {
    for (final String label in labels) {
      rows.add(
        _row(
          OfflineModules.rfiCreateWork,
          enclosuresId(label),
          await _get(
            dio,
            ApiConstants.workRfiEnclosuresPath,
            query: <String, dynamic>{
              'rfiCategory': 'WORK',
              'rfiDescription': <String>[label],
            },
          ),
        ),
      );
    }
  }

  static Future<void> _downloadMaterial(
    Dio dio,
    List<OfflineCacheRow> rows,
  ) async {
    final dynamic projectsRaw = await _get(
      dio,
      ApiConstants.materialRfiProjectsPath,
      query: <String, dynamic>{'category': 'MATERIAL'},
    );
    rows.add(_row(OfflineModules.rfiCreateMaterial, projectsId, projectsRaw));
    final dynamic itemsRaw = await _get(
      dio,
      ApiConstants.materialRfiInspectionItemsPath,
    );
    rows.add(_row(OfflineModules.rfiCreateMaterial, itemsId, itemsRaw));
    rows.add(
      _row(
        OfflineModules.rfiCreateMaterial,
        typesId,
        await _get(dio, ApiConstants.materialRfiInspectionTypesPath),
      ),
    );
    final Set<String> descriptionLabels = <String>{};
    for (final MaterialRfiOption project in parseMaterialRfiProjects(
      projectsRaw,
    )) {
      final dynamic contractsRaw = await _get(
        dio,
        ApiConstants.materialRfiContractsPath,
        query: <String, dynamic>{
          'category': 'MATERIAL',
          'projectId': project.id,
        },
      );
      rows.add(
        _row(
          OfflineModules.rfiCreateMaterial,
          contractsId(project.id),
          contractsRaw,
        ),
      );
      for (final MaterialRfiOption contract in parseMaterialRfiContracts(
        contractsRaw,
      )) {
        rows.add(
          _row(
            OfflineModules.rfiCreateMaterial,
            representativesId(contract.id),
            await _get(
              dio,
              ApiConstants.materialRfiRepresentativesPath,
              query: <String, dynamic>{'contractId': contract.id},
            ),
          ),
        );
      }
    }
    for (final MaterialRfiOption item in parseMaterialRfiInspectionItems(
      itemsRaw,
    )) {
      final int? itemId = int.tryParse(item.id);
      if (itemId == null) {
        continue;
      }
      final dynamic materialsRaw = await _get(
        dio,
        ApiConstants.materialRfiMaterialsByItemPath,
        query: <String, dynamic>{'itemId': itemId},
      );
      rows.add(
        _row(
          OfflineModules.rfiCreateMaterial,
          materialsId(itemId),
          materialsRaw,
        ),
      );
      for (final MaterialRfiMaterial material in parseMaterialRfiMaterials(
        materialsRaw,
      )) {
        final dynamic descriptionsRaw = await _get(
          dio,
          ApiConstants.materialRfiDescriptionsPath,
          query: <String, dynamic>{
            'rfiCategory': 'MATERIAL',
            'materialId': material.id,
          },
        );
        rows.add(
          _row(
            OfflineModules.rfiCreateMaterial,
            materialDescriptionsId(material.id),
            descriptionsRaw,
          ),
        );
        for (final MaterialRfiOption option in parseMaterialRfiDescriptions(
          descriptionsRaw,
        )) {
          if (option.label.trim().isNotEmpty) {
            descriptionLabels.add(option.label.trim());
          }
        }
      }
    }
    for (final String label in descriptionLabels) {
      rows.add(
        _row(
          OfflineModules.rfiCreateMaterial,
          enclosuresId(label),
          await _get(
            dio,
            ApiConstants.materialRfiEnclosuresPath,
            query: <String, dynamic>{
              'rfiCategory': 'MATERIAL',
              'rfiDescription': <String>[label],
            },
          ),
        ),
      );
    }
  }

  static Future<void> _downloadQuality(
    Dio dio,
    List<OfflineCacheRow> rows,
  ) async {
    final dynamic projectsRaw = await _get(
      dio,
      ApiConstants.materialRfiProjectsPath,
      query: <String, dynamic>{'category': qualityRfiCategory},
    );
    rows.add(_row(OfflineModules.rfiCreateQuality, projectsId, projectsRaw));
    final dynamic descriptionsRaw = await _get(
      dio,
      ApiConstants.materialRfiDescriptionsPath,
      query: <String, dynamic>{'rfiCategory': qualityRfiCategory},
    );
    rows.add(
      _row(OfflineModules.rfiCreateQuality, descriptionsId, descriptionsRaw),
    );
    for (final QualityRfiOption project in parseQualityRfiProjects(
      projectsRaw,
    )) {
      final dynamic contractsRaw = await _get(
        dio,
        ApiConstants.materialRfiContractsPath,
        query: <String, dynamic>{
          'category': qualityRfiCategory,
          'projectId': project.id,
        },
      );
      rows.add(
        _row(
          OfflineModules.rfiCreateQuality,
          contractsId(project.id),
          contractsRaw,
        ),
      );
      for (final QualityRfiOption contract in parseQualityRfiContracts(
        contractsRaw,
      )) {
        rows.add(
          _row(
            OfflineModules.rfiCreateQuality,
            representativesId(contract.id),
            await _get(
              dio,
              ApiConstants.qualitySafetyRepresentativesPath,
              query: <String, dynamic>{'contractId': contract.id},
            ),
          ),
        );
        final dynamic typesRaw = await _post(
          dio,
          ApiConstants.structureTypesInActivitiesPath,
          <String, dynamic>{'contract_id_fk': contract.id},
        );
        rows.add(
          _row(
            OfflineModules.rfiCreateQuality,
            structureTypesId(contract.id),
            typesRaw,
          ),
        );
        for (final QualityRfiOption type in parseQualityRfiStructureTypes(
          typesRaw,
        )) {
          final dynamic structuresRaw = await _post(
            dio,
            ApiConstants.activitiesUpdateStructuresPath,
            <String, dynamic>{
              'contract_id_fk': contract.id,
              'structure_type_fk': type.id,
            },
          );
          rows.add(
            _row(
              OfflineModules.rfiCreateQuality,
              structuresId(contract.id, type.id),
              structuresRaw,
            ),
          );
        }
      }
    }
    for (final QualityRfiOption option in parseQualityRfiDescriptions(
      descriptionsRaw,
    )) {
      final String label = option.label.trim();
      if (label.isEmpty) {
        continue;
      }
      rows.add(
        _row(
          OfflineModules.rfiCreateQuality,
          enclosuresId(label),
          await _get(
            dio,
            ApiConstants.materialRfiEnclosuresPath,
            query: <String, dynamic>{
              'rfiCategory': qualityRfiCategory,
              'rfiDescription': <String>[label],
            },
          ),
        ),
      );
    }
  }

  static Future<List<WorkRfiOption>> _mergeWorkOptions(
    OfflineRead read,
    String module,
    List<String> labels,
    String Function(String label) keyOf,
    List<WorkRfiOption> Function(dynamic data) parse,
  ) async {
    final List<WorkRfiOption> merged = <WorkRfiOption>[];
    final Set<String> seen = <String>{};
    for (final String label in labels) {
      final String trimmed = label.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      for (final WorkRfiOption option in parse(
        await _required(read, module, keyOf(trimmed)),
      )) {
        if (seen.add(option.id)) {
          merged.add(option);
        }
      }
    }
    return merged;
  }

  static Future<List<MaterialRfiOption>> _mergeMaterialOptions(
    OfflineRead read,
    List<String> labels,
  ) async {
    final List<MaterialRfiOption> merged = <MaterialRfiOption>[];
    final Set<String> seen = <String>{};
    for (final String label in labels) {
      final String trimmed = label.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      for (final MaterialRfiOption option in parseMaterialRfiEnclosures(
        await _required(
          read,
          OfflineModules.rfiCreateMaterial,
          enclosuresId(trimmed),
        ),
      )) {
        if (seen.add(option.id)) {
          merged.add(option);
        }
      }
    }
    return merged;
  }

  static Future<Object?> _required(
    OfflineRead read,
    String module,
    String serverId,
  ) async {
    final String? raw = await _raw(read, module, serverId);
    if (raw == null) {
      throw const OfflineCreateLookupMissing();
    }
    return jsonDecode(raw);
  }

  static Future<Object?> _optional(
    OfflineRead read,
    String module,
    String serverId,
  ) async {
    final String? raw = await _raw(read, module, serverId);
    if (raw == null) {
      return null;
    }
    return jsonDecode(raw);
  }

  static Future<String?> _raw(
    OfflineRead read,
    String module,
    String serverId,
  ) async {
    final String userId =
        read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      throw StateError('Not signed in.');
    }
    final OfflineStore store = await read(offlineStoreProvider.future);
    return store.readCache(userId: userId, module: module, serverId: serverId);
  }

  static OfflineCacheRow _row(String module, String serverId, Object? data) {
    return (module: module, serverId: serverId, json: jsonEncode(data));
  }

  static Future<dynamic> _get(
    Dio dio,
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final Response<dynamic> response = await dio.get<dynamic>(
      path,
      queryParameters: query,
    );
    return response.data;
  }

  static Future<dynamic> _post(
    Dio dio,
    String path,
    Map<String, dynamic> body,
  ) async {
    final Response<dynamic> response = await dio.post<dynamic>(
      path,
      data: body,
    );
    return response.data;
  }

  static Map<String, dynamic> _object(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  static String _text(Object? value) {
    if (value == null) {
      return '';
    }
    final String text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') {
      return '';
    }
    return text;
  }
}

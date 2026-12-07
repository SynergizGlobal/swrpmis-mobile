import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_flow_provider.dart';
import 'package:uuid/uuid.dart';

/// Writes or updates the local inspection draft for one RFI. Same client UUID
/// on every later edit.
class OfflineInspectionDraft {
  static Future<List<String>> save(
    Ref ref, {
    required String userId,
    required RfiInspectionFlowState state,
    required Map<String, dynamic> data,
    required String uploadedBy,
    String? expectedStatus,
    Map<String, dynamic>? checklist,
    String? siteImagePath,
    String? enclosurePath,
    String? enclosureName,
    String? enclosureDescription,
  }) async {
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final String serverRfiId = '${state.args.rfiId}';
    final Draft? existing = await store.openDraft(
      userId: userId,
      module: OfflineModules.draftInspection,
      serverRfiId: serverRfiId,
    );
    final String clientUuid = existing?.clientUuid ?? const Uuid().v4();
    final Map<String, dynamic> payload = existing == null
        ? <String, dynamic>{}
        : _object(existing.payloadJson);
    payload['data'] = data;
    payload['rfiCategory'] = state.args.rfiCategory;
    payload['uploadedBy'] = uploadedBy;
    payload['ui'] = _ui(state);
    if (checklist != null) {
      final List<dynamic> rows = _list(payload['checklists']);
      final String key =
          '${checklist['enclosureName']}|${checklist['rfiDescription']}';
      rows.removeWhere((dynamic row) {
        if (row is! Map) {
          return false;
        }
        final Object? body = row['body'];
        if (body is! Map) {
          return false;
        }
        return '${body['enclosureName']}|${body['rfiDescription']}' == key;
      });
      rows.add(<String, dynamic>{'uploaded': false, 'body': checklist});
      payload['checklists'] = rows;
    }
    final List<String> localImages = _paths(payload['siteImages']);
    if (siteImagePath != null && siteImagePath.trim().isNotEmpty) {
      final String copied = await _copy(
        store,
        draftId: clientUuid,
        sourcePath: siteImagePath,
        kind: 'site_image',
      );
      final List<dynamic> images = _list(payload['siteImages']);
      images.add(<String, dynamic>{
        'path': copied,
        'uploadedBy': uploadedBy,
        'uploaded': false,
      });
      payload['siteImages'] = images;
      localImages.add(copied);
    }
    if (enclosurePath != null && enclosurePath.trim().isNotEmpty) {
      final String copied = await _copy(
        store,
        draftId: clientUuid,
        sourcePath: enclosurePath,
        kind: 'enclosure',
      );
      final List<dynamic> files = _list(payload['enclosures']);
      files.add(<String, dynamic>{
        'path': copied,
        'enclosureName': enclosureName ?? '',
        'rfiDescription': enclosureDescription ?? '',
        'uploaded': false,
      });
      payload['enclosures'] = files;
    }
    final String? selfie = state.selfiePath;
    if (selfie != null && selfie.trim().isNotEmpty) {
      payload['selfiePath'] = await _copy(
        store,
        draftId: clientUuid,
        sourcePath: selfie,
        kind: 'selfie',
      );
    }
    final List<Map<String, dynamic>> supporting = <Map<String, dynamic>>[];
    for (final RfiLocalSupportingDoc doc in rfiSupportingUploads(
      state.supportingDocuments,
    )) {
      final String copied = await _copy(
        store,
        draftId: clientUuid,
        sourcePath: doc.path,
        kind: 'supporting',
      );
      supporting.add(<String, dynamic>{
        'path': copied,
        'description': doc.description,
      });
    }
    if (supporting.isNotEmpty) {
      payload['supporting'] = supporting;
    }
    final String? report = state.testReportPath;
    if (report != null && report.trim().isNotEmpty) {
      payload['testReportPath'] = await _copy(
        store,
        draftId: clientUuid,
        sourcePath: report,
        kind: 'test_report',
      );
    }
    await store.upsertDraft(
      clientUuid: clientUuid,
      userId: userId,
      module: OfflineModules.draftInspection,
      serverRfiId: serverRfiId,
      payloadJson: jsonEncode(payload),
      state: 'draft',
      expectedStatus: expectedStatus ?? existing?.expectedStatus,
      serverMessage: null,
    );
    ref.read(draftsRevisionProvider.notifier).state++;
    return localImages;
  }

  static Future<Map<String, dynamic>?> read(
    Ref ref, {
    required String userId,
    required int rfiId,
  }) async {
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final Draft? draft = await store.openDraft(
      userId: userId,
      module: OfflineModules.draftInspection,
      serverRfiId: '$rfiId',
    );
    if (draft == null) {
      return null;
    }
    return _object(draft.payloadJson);
  }

  static Future<String> _copy(
    OfflineStore store, {
    required String draftId,
    required String sourcePath,
    required String kind,
  }) async {
    final String copied = await store.copyIntoDraft(
      draftId: draftId,
      sourcePath: sourcePath,
      kind: kind,
    );
    final List<DraftFile> files = await store.filesFor(draftId);
    final bool known = files.any((DraftFile file) => file.localPath == copied);
    if (!known) {
      await store.addFile(
        draftId: draftId,
        localPath: copied,
        fileName: copied.split('/').last,
        kind: kind,
      );
    }
    return copied;
  }

  static Map<String, dynamic> _ui(RfiInspectionFlowState state) {
    return <String, dynamic>{
      'chainage': state.chainage,
      'location': state.location,
      'representative': state.contractorRepresentative,
      'contractorDescription': state.contractorDescription,
      'testInSiteLab': state.testInSiteLab,
      'engineerStatus': state.engineerStatus,
      'engineerRemarks': state.engineerRemarks,
      'measurements': state.measurements
          .map(
            (RfiInspectionMeasurementRow row) => <String, dynamic>{
              'activityName': row.activityName,
              'component': row.component,
              'element': row.element,
              'description': row.description,
              'activityIdFk': row.activityIdFk,
              'type': row.type,
              'units': row.units,
              'length': row.length,
              'breadth': row.breadth,
              'height': row.height,
              'weight': row.weight,
              'no': row.no,
              'totalQty': row.totalQty,
            },
          )
          .toList(growable: false),
    };
  }

  static Map<String, dynamic> _object(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  static List<dynamic> _list(Object? value) {
    if (value is List) {
      return List<dynamic>.from(value);
    }
    return <dynamic>[];
  }

  static List<String> _paths(Object? value) {
    final List<String> paths = <String>[];
    if (value is! List) {
      return paths;
    }
    for (final dynamic item in value) {
      if (item is Map && item['path'] != null) {
        paths.add(item['path'].toString());
      }
    }
    return paths;
  }
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_codecs.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/domain/quality_test_register_detail.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/domain/quality_test_register_list.dart';
import 'package:swr_pmis_mobile/src/features/quality_test_register/domain/quality_test_register_parse.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_category_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_checklist_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_catalog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/offline_rfi_create.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_menu_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_catalog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_list_kind.dart';

typedef OfflineRead = T Function<T>(ProviderListenable<T> provider);

class OfflineReads {
  static Future<List<RfiListItem>> rfiList(
    OfflineRead read,
    RfiListKind kind,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.list(kind),
      serverId: OfflineModules.listServerId,
    );
    final List<RfiListItem> cached = _maps(
      data,
    ).map(RfiListItem.fromJson).toList(growable: false);
    final List<RfiListItem> pending = await OfflineRfiCreate.pendingListItems(
      read,
      kind,
    );
    if (pending.isEmpty) {
      return cached;
    }
    return <RfiListItem>[...pending, ...cached];
  }

  static Future<RfiCategoryAccess> categoryAccess(
    OfflineRead read,
    String category,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiCategoryAccess,
      serverId: category,
    );
    if (data is! Map) {
      return const RfiCategoryAccess(viewOnly: true, canCreate: false);
    }
    return RfiCategoryAccess(
      viewOnly: parseRfiViewOnly(data['viewOnly']),
      canCreate: parseRfiCanCreate(data['canCreate']),
    );
  }

  static Future<RfiMenuAccess> menu(OfflineRead read) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiMenu,
      serverId: OfflineModules.menuServerId,
      missing: null,
    );
    if (data is! Map) {
      return const RfiMenuAccess(
        showHome: false,
        showMaterialRfi: false,
        showWorkRfi: false,
        showQualitySafetyRfi: false,
        showInspection: false,
        showValidation: false,
        showRfiLog: false,
        showAssignExecutive: false,
        showReferenceForms: false,
      );
    }
    return RfiMenuAccess.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<RfiInspectionAccess> inspectionAccess(
    OfflineRead read,
    String category,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiInspectionAccess,
      serverId: category,
    );
    if (data is! Map) {
      return const RfiInspectionAccess(
        permissionType: '',
        message: 'Inspection access was not in the last sync.',
        accessType: '',
        hasAccess: false,
      );
    }
    return RfiInspectionAccess.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<RfiInspectionCatalog> inspectionQueue(
    OfflineRead read,
    RfiInspectionFilter filter,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiInspectionQueue,
      serverId: OfflineModules.queueServerId,
    );
    if (data is! Map) {
      throw StateError('Inspection list was not in the last sync.');
    }
    final RfiInspectionCatalog catalog = decodeInspectionCatalog(
      Map<String, dynamic>.from(data),
    );
    final String category = filter.rfiCategory?.trim() ?? '';
    if (category.isEmpty) {
      return catalog;
    }
    return catalog.copyWithRows(
      catalog.rows
          .where((row) => row.rfiCategory == category)
          .toList(growable: false),
    );
  }

  static Future<RfiInspectionDetails> inspectionDetails(
    OfflineRead read,
    int rfiId,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiDetails,
      serverId: '$rfiId',
    );
    if (data is! Map) {
      throw StateError('This RFI was not in the last sync.');
    }
    return RfiInspectionDetails.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<List<RfiChecklistItem>> checklist(
    OfflineRead read, {
    required int rfiId,
    required String enclosureName,
    required String rfiDescription,
  }) async {
    final String? raw = await _raw(
      read,
      module: OfflineModules.rfiChecklist,
      serverId: '$rfiId|$enclosureName|$rfiDescription',
    );
    if (raw == null) {
      return const <RfiChecklistItem>[];
    }
    return parseRfiChecklistItems(jsonDecode(raw));
  }

  static Future<RfiValidationCatalog> validationQueue(OfflineRead read) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.rfiValidation,
      serverId: OfflineModules.queueServerId,
    );
    if (data is! Map) {
      throw StateError('Validation queue was not in the last sync.');
    }
    return decodeValidationCatalog(Map<String, dynamic>.from(data));
  }

  static Future<QualityTestRegisterSnapshot> qualityList(
    OfflineRead read,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.qtrList,
      serverId: OfflineModules.listServerId,
    );
    if (data is! Map) {
      throw StateError('Quality test register was not in the last sync.');
    }
    return decodeQualitySnapshot(Map<String, dynamic>.from(data));
  }

  static Future<QualityTestObligationDetail> qualityDetail(
    OfflineRead read,
    int id,
  ) async {
    final Object? data = await _json(
      read,
      module: OfflineModules.qtrDetail,
      serverId: '$id',
    );
    return parseQualityTestObligationDetail(data);
  }

  static Future<DateTime?> syncedAt(OfflineRead read, String module) async {
    final String userId = _userId(read);
    final OfflineStore store = await read(offlineStoreProvider.future);
    final row = await store.meta(userId, module);
    return row?.lastSuccessAt;
  }

  static Future<Object?> _json(
    OfflineRead read, {
    required String module,
    required String serverId,
    Object? missing = missingSentinel,
  }) async {
    final String? raw = await _raw(read, module: module, serverId: serverId);
    if (raw == null) {
      if (!identical(missing, missingSentinel)) {
        return missing;
      }
      throw StateError('Not in the last sync.');
    }
    return jsonDecode(raw);
  }

  static Future<String?> _raw(
    OfflineRead read, {
    required String module,
    required String serverId,
  }) async {
    final OfflineStore store = await read(offlineStoreProvider.future);
    return store.readCache(
      userId: _userId(read),
      module: module,
      serverId: serverId,
    );
  }

  static String _userId(OfflineRead read) {
    final String userId =
        read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      throw StateError('Not signed in.');
    }
    return userId;
  }

  static List<Map<String, dynamic>> _maps(Object? data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((Map item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (data is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(data);
      for (final String key in const <String>[
        'data',
        'result',
        'content',
        'list',
        'records',
      ]) {
        final Object? nested = map[key];
        if (nested is List) {
          return _maps(nested);
        }
      }
    }
    return const <Map<String, dynamic>>[];
  }
}

const Object missingSentinel = Object();

import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_list_kind.dart';

/// Cache and draft module names. Draft modules are the ones Sync to System sends.
class OfflineModules {
  static const String rfiListMaterial = 'rfi_list_material';
  static const String rfiListWork = 'rfi_list_work';
  static const String rfiListQuality = 'rfi_list_quality';
  static const String rfiMenu = 'rfi_menu';
  static const String rfiCategoryAccess = 'rfi_category_access';
  static const String rfiInspectionAccess = 'rfi_inspection_access';
  static const String rfiInspectionQueue = 'rfi_inspection_queue';
  static const String rfiDetails = 'rfi_details';
  static const String rfiChecklist = 'rfi_checklist';
  static const String rfiValidation = 'rfi_validation';
  static const String qtrList = 'qtr_list';
  static const String qtrDetail = 'qtr_detail';
  static const String rfiCreateWork = 'rfi_create_work';
  static const String rfiCreateMaterial = 'rfi_create_material';
  static const String rfiCreateQuality = 'rfi_create_quality';

  static const String draftInspection = 'rfi_inspection';
  static const String draftValidation = 'rfi_validation';
  static const String draftWorkCreate = 'rfi_work_create';
  static const String draftMaterialCreate = 'rfi_material_create';
  static const String draftQualityCreate = 'rfi_quality_create';

  /// Download groups. Offline mode can be turned on only when every group
  /// succeeded on the last run.
  static const List<String> pack = <String>[
    'rfi_lists',
    'rfi_inspection',
    'rfi_validation',
    'quality_test_register',
    'rfi_create',
  ];

  static const Map<String, String> packLabels = <String, String>{
    'rfi_lists': 'RFI lists',
    'rfi_inspection': 'RFI inspection',
    'rfi_validation': 'Validation queue',
    'quality_test_register': 'Quality test register',
    'rfi_create': 'RFI create lookups',
  };

  static String list(RfiListKind kind) {
    return switch (kind) {
      RfiListKind.material => rfiListMaterial,
      RfiListKind.work => rfiListWork,
      RfiListKind.quality => rfiListQuality,
    };
  }

  static const String listServerId = 'list';
  static const String menuServerId = 'menu';
  static const String queueServerId = 'queue';

  static const Set<String> openDraftStates = <String>{
    'draft',
    'pending',
    'failed',
  };
}

/// Why offline sign-in is refused. Null means the typed user may enter.
String? offlineLoginDenial({
  required bool hasSnapshot,
  required String typedUserId,
  required String typedPassword,
  required String? storedUserId,
  required String? storedPassword,
}) {
  if (!hasSnapshot) {
    return 'Download required data for offline field/site while you are online before using offline mode.';
  }
  final String typed = typedUserId.trim();
  final String stored = storedUserId?.trim() ?? '';
  if (stored.isEmpty || storedPassword == null || storedPassword.isEmpty) {
    return 'Saved password was cleared. Sign in online to use this phone offline again.';
  }
  if (typed.isEmpty || typed != stored || typedPassword != storedPassword) {
    return 'Offline sign-in only works for the user who synced on this phone.';
  }
  return null;
}

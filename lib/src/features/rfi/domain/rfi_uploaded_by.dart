import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';

String rfiInspectionUploadedBy(RfiUserRole role) {
  switch (role) {
    case RfiUserRole.contractor:
    case RfiUserRole.contractorRep:
      return 'CON';
    case RfiUserRole.engineer:
    case RfiUserRole.dyHodEngineer:
    case RfiUserRole.hod:
    case RfiUserRole.dyHod:
    case RfiUserRole.superUser:
    case RfiUserRole.itAdmin:
    case RfiUserRole.unknown:
      // Web inspection uploadSiteImage / enclosure upload: ENGG or CON.
      return 'ENGG';
  }
}

/// `/rfi/inspection/uploadSiteImage` stores engineer photos only for ENGG.
/// Older drafts may still have AE or ENG from the previous mapping.
String rfiSiteImageUploadedBy(String? uploadedBy) {
  final String value = uploadedBy?.trim().toUpperCase() ?? '';
  if (value.isEmpty || value == 'CON') {
    return 'CON';
  }
  return 'ENGG';
}

String rfiChecklistUploadedBy(RfiUserRole role) {
  if (role == RfiUserRole.contractor || role == RfiUserRole.contractorRep) {
    return 'CON';
  }
  return 'engg';
}

bool rfiIsContractorUploader(String? uploadedBy) {
  return uploadedBy?.trim().toUpperCase() == 'CON';
}

bool rfiIsEngineerUploader(String? uploadedBy) {
  final String value = uploadedBy?.trim().toUpperCase() ?? '';
  return value == 'ENG' ||
      value == 'ENGG' ||
      value == 'AE' ||
      value.startsWith('ENG');
}

bool rfiRoleIsContractorSide(RfiUserRole role) {
  return role == RfiUserRole.contractor || role == RfiUserRole.contractorRep;
}

bool rfiRoleIsEngineerSide(RfiUserRole role) {
  return role == RfiUserRole.engineer ||
      role == RfiUserRole.dyHodEngineer ||
      role == RfiUserRole.hod ||
      role == RfiUserRole.dyHod;
}

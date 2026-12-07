import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';

enum RfiUserRole {
  superUser,
  contractor,
  contractorRep,
  engineer,
  hod,
  dyHod,
  dyHodEngineer,
  itAdmin,
  unknown,
}

class RfiUserRoleResolver {
  const RfiUserRoleResolver._();

  static RfiUserRole fromSession(AuthSession? session) {
    if (session == null) {
      return RfiUserRole.unknown;
    }
    return fromFields(
      userTypeFk: session.userTypeFk,
      userRoleNameFk: session.userRoleNameFk,
    );
  }

  static RfiUserRole fromFields({
    required String userTypeFk,
    required String userRoleNameFk,
  }) {
    final String userType = userTypeFk.trim();
    final String roleName = userRoleNameFk.trim();

    if (roleName == 'Data Admin') {
      if (userType == 'Officer (Jr./Sr. Scale)') {
        return RfiUserRole.dyHodEngineer;
      }
      return RfiUserRole.dyHod;
    }
    if (roleName == 'IT Admin') {
      return RfiUserRole.itAdmin;
    }
    if (roleName == 'Super User') {
      return RfiUserRole.superUser;
    }
    if (userType == 'Contractor') {
      return RfiUserRole.contractor;
    }
    if (userType == 'Contractor Rep') {
      return RfiUserRole.contractorRep;
    }
    if (userType == 'Officer (Jr./Sr. Scale)') {
      return RfiUserRole.engineer;
    }
    if (userType == 'HOD') {
      return RfiUserRole.hod;
    }
    return RfiUserRole.unknown;
  }
}

extension RfiUserRolePermissions on RfiUserRole {
  bool get canCreateRfi =>
      this == RfiUserRole.contractor || this == RfiUserRole.itAdmin;

  bool get canViewInspection =>
      this == RfiUserRole.hod ||
      this == RfiUserRole.engineer ||
      this == RfiUserRole.contractor ||
      this == RfiUserRole.contractorRep ||
      this == RfiUserRole.dyHod ||
      this == RfiUserRole.dyHodEngineer ||
      this == RfiUserRole.itAdmin;

  bool get canViewRfiLog => this != RfiUserRole.unknown;

  bool get canViewValidation =>
      this == RfiUserRole.hod ||
      this == RfiUserRole.engineer ||
      this == RfiUserRole.dyHod ||
      this == RfiUserRole.dyHodEngineer ||
      this == RfiUserRole.itAdmin;

  bool get canAssignExecutive =>
      this == RfiUserRole.engineer ||
      this == RfiUserRole.dyHodEngineer ||
      this == RfiUserRole.hod ||
      this == RfiUserRole.dyHod ||
      this == RfiUserRole.itAdmin;

  bool get canViewInspectionReferenceForm => this == RfiUserRole.itAdmin;

  /// Contractor may edit RFIs only in early workflow statuses (WCR matrix).
  bool canEditRfi(String status) {
    if (this != RfiUserRole.contractor) {
      return false;
    }
    return _contractorEditableStatuses.contains(status.trim().toUpperCase());
  }

  bool canDeleteRfi(String status) {
    if (this == RfiUserRole.itAdmin) {
      return true;
    }
    if (this != RfiUserRole.contractor) {
      return false;
    }
    return _contractorEditableStatuses.contains(status.trim().toUpperCase());
  }

  bool canStartInspection(String status) {
    final String s = status.toUpperCase();
    if (this == RfiUserRole.contractorRep) {
      return s == 'CREATED' ||
          s == 'UPDATED' ||
          s == 'RESCHEDULED' ||
          s == 'REASSIGNED' ||
          s == 'CON_INSP_ONGOING' ||
          s == 'UNDER_CON_RECTIFICATION';
    }
    if (this == RfiUserRole.engineer || this == RfiUserRole.dyHodEngineer) {
      return s == 'INSPECTED_BY_CON' ||
          s == 'AE_INSP_ONGOING' ||
          s == 'UNDER_ENGG_RECTIFICATION';
    }
    return false;
  }

  bool canSubmitInspection(String status) {
    final String s = status.toUpperCase();
    if (this == RfiUserRole.contractorRep) {
      return s == 'CREATED' ||
          s == 'UPDATED' ||
          s == 'RESCHEDULED' ||
          s == 'REASSIGNED' ||
          s == 'CON_INSP_ONGOING' ||
          s == 'UNDER_CON_RECTIFICATION';
    }
    if (this == RfiUserRole.engineer || this == RfiUserRole.dyHodEngineer) {
      return s == 'INSPECTED_BY_CON' ||
          s == 'AE_INSP_ONGOING' ||
          s == 'INSPECTED_BY_AE' ||
          s == 'UNDER_ENGG_RECTIFICATION';
    }
    return false;
  }

  bool canUploadAttachments(String status) {
    final String s = status.toUpperCase();
    if (this == RfiUserRole.contractorRep) {
      return s == 'INSPECTED_BY_CON' ||
          s == 'AE_INSP_ONGOING' ||
          s == 'INSPECTED_BY_AE' ||
          s == 'UNDER_CON_RECTIFICATION' ||
          s == 'VALIDATION_PENDING' ||
          s == 'VALIDATION PENDING' ||
          s == 'INSPECTION_DONE' ||
          s == 'INSPECTION DONE';
    }
    if (this != RfiUserRole.engineer && this != RfiUserRole.dyHodEngineer) {
      return false;
    }
    return s == 'AE_INSP_ONGOING' ||
        s == 'INSPECTED_BY_AE' ||
        s == 'UNDER_ENGG_RECTIFICATION' ||
        s == 'VALIDATION_PENDING' ||
        s == 'VALIDATION PENDING' ||
        s == 'INSPECTION_DONE' ||
        s == 'INSPECTION DONE';
  }

  bool canUploadTestResults(String status) {
    final String s = status.toUpperCase();
    if (this == RfiUserRole.contractorRep) {
      return s == 'INSPECTED_BY_CON' ||
          s == 'AE_INSP_ONGOING' ||
          s == 'INSPECTED_BY_AE' ||
          s == 'UNDER_CON_RECTIFICATION' ||
          s == 'VALIDATION_PENDING' ||
          s == 'VALIDATION PENDING' ||
          s == 'INSPECTION_DONE' ||
          s == 'INSPECTION DONE';
    }
    if (this != RfiUserRole.engineer && this != RfiUserRole.dyHodEngineer) {
      return false;
    }
    return s == 'AE_INSP_ONGOING' ||
        s == 'INSPECTED_BY_AE' ||
        s == 'UNDER_ENGG_RECTIFICATION' ||
        s == 'VALIDATION_PENDING' ||
        s == 'VALIDATION PENDING' ||
        s == 'INSPECTION_DONE' ||
        s == 'INSPECTION DONE';
  }

  bool canSendForValidation(String status) {
    final String s = status.toUpperCase();
    if ((this == RfiUserRole.engineer || this == RfiUserRole.dyHodEngineer) &&
        (s == 'INSPECTED_BY_AE' || s == 'INSPECTION BY AE')) {
      return true;
    }
    return false;
  }

  bool canRejectOrClose(String status) {
    final String s = status.toUpperCase();
    if ((this == RfiUserRole.dyHod ||
            this == RfiUserRole.dyHodEngineer ||
            this == RfiUserRole.hod) &&
        (s == 'VALIDATION_PENDING' || s == 'VALIDATION PENDING')) {
      return true;
    } else if ((this == RfiUserRole.engineer ||
            this == RfiUserRole.dyHodEngineer) &&
        (s == 'INSPECTED_BY_AE' ||
            s == 'INSPECTION BY AE' ||
            s == 'VALIDATION_PENDING' ||
            s == 'VALIDATION PENDING')) {
      return true;
    }
    return false;
  }

  /// Reopen closed RFIs (`INSPECTION_DONE`). WORK also requires RFI Required
  /// Yes (Word doc); other categories are allowed without that gate.
  bool canReopenRfi({
    required String status,
    required String rfiCategory,
    required String isRfiRequired,
  }) {
    final String s = status.trim().toUpperCase();
    if (s != 'INSPECTION_DONE' && s != 'INSPECTION DONE') {
      return false;
    }
    if (this != RfiUserRole.engineer &&
        this != RfiUserRole.dyHod &&
        this != RfiUserRole.dyHodEngineer &&
        this != RfiUserRole.hod) {
      return false;
    }
    final String category = rfiCategory.trim().toUpperCase();
    if (category == 'WORK') {
      return isRfiRequiredYes(isRfiRequired);
    }
    return true;
  }

  bool canViewRfi(String status) {
    return true;
  }

  bool canChangeExecutive(String status) {
    final String s = status.toUpperCase();
    if (this == RfiUserRole.engineer ||
        this == RfiUserRole.dyHodEngineer ||
        this == RfiUserRole.hod ||
        this == RfiUserRole.dyHod ||
        this == RfiUserRole.itAdmin) {
      return s.isEmpty ||
          s == 'CREATED' ||
          s == 'UPDATED' ||
          s == 'RESCHEDULED' ||
          s == 'REASSIGNED' ||
          s == 'CON_INSP_ONGOING' ||
          s == 'INSPECTED_BY_CON';
    }
    return false;
  }
}

/// True when [isRfiRequired] is an affirmative Yes (Word/web gate).
bool isRfiRequiredYes(String isRfiRequired) {
  final String text = isRfiRequired.trim().toLowerCase();
  return text == 'yes' || text == 'y' || text == 'true' || text == '1';
}

/// The role used for inspection actions. Roles mobile cannot work out from
/// the user type fall back to the server's `/inspection-access` answer
/// (ENGINEER or CONTRACTOR), which is what the web relies on.
const Set<String> _contractorEditableStatuses = <String>{
  'CREATED',
  'OPEN',
  'UPDATED',
  'RESCHEDULED',
  'REASSIGNED',
};

RfiUserRole rfiInspectionRole(RfiUserRole sessionRole, String accessType) {
  final bool known =
      sessionRole != RfiUserRole.unknown &&
      sessionRole != RfiUserRole.superUser &&
      sessionRole != RfiUserRole.itAdmin;
  if (known) {
    return sessionRole;
  }
  return switch (accessType.trim().toUpperCase()) {
    'ENGINEER' => RfiUserRole.engineer,
    'CONTRACTOR' => RfiUserRole.contractorRep,
    _ => sessionRole,
  };
}

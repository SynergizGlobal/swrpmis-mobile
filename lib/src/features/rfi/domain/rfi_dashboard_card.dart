import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_menu.dart';

class RfiDashboardCardTarget {
  const RfiDashboardCardTarget({
    required this.label,
    required this.accessKey,
    required this.section,
    required this.filterStatus,
    required this.caption,
  });

  final String label;

  /// Key in `GET /rfi/home-access` → `cardAccess`.
  final String accessKey;
  final RfiMenuId section;
  final List<String> filterStatus;
  final String caption;

  RfiInspectionFilter get filter =>
      RfiInspectionFilter(filterStatus: filterStatus);

  static const RfiDashboardCardTarget created = RfiDashboardCardTarget(
    label: 'RFI Created',
    accessKey: 'RFI_CREATED',
    section: RfiMenuId.inspection,
    filterStatus: <String>[],
    caption: '',
  );

  static const RfiDashboardCardTarget reopened = RfiDashboardCardTarget(
    label: 'RFI Reopened',
    accessKey: 'RFI_REOPENED',
    section: RfiMenuId.inspection,
    filterStatus: <String>['REOPENED'],
    caption: 'Reopened',
  );

  static const RfiDashboardCardTarget scheduled = RfiDashboardCardTarget(
    label: 'RFI Scheduled',
    accessKey: 'RFI_SCHEDULED',
    section: RfiMenuId.inspection,
    filterStatus: <String>[
      'CREATED',
      'UPDATED',
      'REASSIGNED',
      'CON_INSP_ONGOING',
      'UNDER_CON_RECTIFICATION',
    ],
    caption: 'Scheduled',
  );

  static const RfiDashboardCardTarget rescheduled = RfiDashboardCardTarget(
    label: 'RFI Rescheduled',
    accessKey: 'RFI_RESCHEDULED',
    section: RfiMenuId.inspection,
    filterStatus: <String>['RESCHEDULED'],
    caption: 'Rescheduled',
  );

  static const RfiDashboardCardTarget submitted = RfiDashboardCardTarget(
    label: 'RFI Submitted',
    accessKey: 'RFI_SUBMITTED',
    section: RfiMenuId.inspection,
    filterStatus: <String>['INSPECTED_BY_CON', 'UNDER_ENGG_RECTIFICATION'],
    caption: 'Submitted',
  );

  /// Destination is Validation when `hasValidationPageAccess`, else Log.
  static const RfiDashboardCardTarget validationPending =
      RfiDashboardCardTarget(
        label: 'Validation Pending',
        accessKey: 'VALIDATION_PENDING',
        section: RfiMenuId.validation,
        filterStatus: <String>['VALIDATION_PENDING'],
        caption: 'Validation Pending',
      );

  static const RfiDashboardCardTarget approved = RfiDashboardCardTarget(
    label: 'RFI Approved',
    accessKey: 'RFI_APPROVED',
    section: RfiMenuId.log,
    filterStatus: <String>['APPROVED'],
    caption: 'Approved',
  );

  static const RfiDashboardCardTarget rejected = RfiDashboardCardTarget(
    label: 'RFI Rejected',
    accessKey: 'RFI_REJECTED',
    section: RfiMenuId.log,
    filterStatus: <String>['REJECTED'],
    caption: 'Rejected',
  );

  static const RfiDashboardCardTarget closed = RfiDashboardCardTarget(
    label: 'RFI Closed',
    accessKey: 'RFI_CLOSED',
    section: RfiMenuId.log,
    filterStatus: <String>['CLOSED'],
    caption: 'Closed',
  );

  static const List<RfiDashboardCardTarget> all = <RfiDashboardCardTarget>[
    created,
    reopened,
    scheduled,
    rescheduled,
    submitted,
    validationPending,
    approved,
    rejected,
    closed,
  ];

  static RfiDashboardCardTarget? forLabel(String label) {
    for (final RfiDashboardCardTarget target in all) {
      if (target.label == label) {
        return target;
      }
    }
    return null;
  }

  static RfiDashboardCardTarget? forAccessKey(String accessKey) {
    for (final RfiDashboardCardTarget target in all) {
      if (target.accessKey == accessKey) {
        return target;
      }
    }
    return null;
  }
}

String? rfiDashboardStatusCaption(List<String> filterStatus) {
  if (filterStatus.isEmpty) {
    return null;
  }
  for (final RfiDashboardCardTarget target in RfiDashboardCardTarget.all) {
    if (target.caption.isEmpty) {
      continue;
    }
    if (_sameStrings(target.filterStatus, filterStatus)) {
      return target.caption;
    }
  }
  return null;
}

bool _sameStrings(List<String> left, List<String> right) {
  if (identical(left, right)) {
    return true;
  }
  if (left.length != right.length) {
    return false;
  }
  for (int index = 0; index < left.length; index++) {
    if (left[index] != right[index]) {
      return false;
    }
  }
  return true;
}

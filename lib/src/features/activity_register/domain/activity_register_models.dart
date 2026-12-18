class ActivityRegisterPermissions {
  const ActivityRegisterPermissions({
    required this.canView,
    required this.canEdit,
    required this.canDelete,
    required this.canClearActuals,
  });

  static const ActivityRegisterPermissions none = ActivityRegisterPermissions(
    canView: false,
    canEdit: false,
    canDelete: false,
    canClearActuals: false,
  );

  final bool canView;
  final bool canEdit;
  final bool canDelete;
  final bool canClearActuals;

  bool get canChange => canEdit || canDelete || canClearActuals;
}

class ActivityRegisterContract {
  const ActivityRegisterContract({
    required this.contractId,
    required this.contractShortName,
    required this.projectId,
    required this.projectName,
  });

  final String contractId;
  final String contractShortName;
  final String projectId;
  final String projectName;

  /// Web label: `{contractId} - {contractShortName}`.
  String get contractLabel {
    if (contractShortName.isEmpty) {
      return contractId;
    }
    if (contractId.isEmpty) {
      return contractShortName;
    }
    return '$contractId - $contractShortName';
  }

  /// Web Project dropdown shows [projectName] only.
  String get projectLabel {
    if (projectName.isNotEmpty) {
      return projectName;
    }
    return projectId;
  }
}

class ActivityRegisterOption {
  const ActivityRegisterOption({required this.id, required this.label});

  final String id;
  final String label;
}

class ActivityRow {
  const ActivityRow({
    required this.activityId,
    required this.taskCode,
    required this.component,
    required this.componentId,
    required this.activityName,
    required this.unit,
    required this.scope,
    required this.completed,
    required this.weightage,
    required this.baselineStart,
    required this.baselineFinish,
    required this.expectedStart,
    required this.expectedFinish,
    required this.actualStart,
    required this.actualFinish,
    required this.lastUpdatedOn,
    required this.status,
    required this.progressCount,
    required this.structureType,
    required this.structure,
  });

  final int activityId;
  final String taskCode;
  final String component;
  final String componentId;
  final String activityName;
  final String unit;
  final double? scope;
  final double completed;
  final double? weightage;
  final String baselineStart;
  final String baselineFinish;
  final String expectedStart;
  final String expectedFinish;
  final String actualStart;
  final String actualFinish;
  final String lastUpdatedOn;
  final String status;
  final int progressCount;
  final String structureType;
  final String structure;

  /// Guide: completed / scope × 100. Zero when scope is missing or not positive.
  double get completionPercent {
    final double? total = scope;
    if (total == null || total <= 0) {
      return 0;
    }
    return (completed / total) * 100;
  }

  /// Guide: scope − completed, never below zero. Zero when scope is missing.
  double get balance {
    final double? total = scope;
    if (total == null) {
      return 0;
    }
    final double value = total - completed;
    return value < 0 ? 0 : value;
  }

  bool get canDelete {
    return actualStart.trim().isEmpty && completed == 0 && progressCount <= 0;
  }

  bool get canClearActuals {
    return completed > 0 || actualStart.trim().isNotEmpty;
  }
}

class ActivityLinkedRfi {
  const ActivityLinkedRfi({
    required this.rfiId,
    required this.rfiNumber,
    required this.inspectionDate,
    required this.closedDate,
    required this.inspectedBy,
    required this.closedBy,
    required this.quantity,
    required this.remarks,
    required this.status,
  });

  final int rfiId;
  final String rfiNumber;
  final String inspectionDate;
  final String closedDate;
  final String inspectedBy;
  final String closedBy;
  final double? quantity;
  final String remarks;
  final String status;
}

class ActivityRevisionChange {
  const ActivityRevisionChange({
    required this.field,
    required this.oldValue,
    required this.newValue,
  });

  final String field;
  final String oldValue;
  final String newValue;
}

class ActivityRevision {
  const ActivityRevision({
    required this.revisionNo,
    required this.changedAt,
    required this.changedBy,
    required this.action,
    required this.changes,
    required this.reason,
  });

  final int revisionNo;
  final String changedAt;
  final String changedBy;
  final String action;
  final List<ActivityRevisionChange> changes;
  final String reason;
}

/// One audit-table row. A revision with several [ActivityRevision.changes]
/// becomes several lines that repeat rev, date, user, and reason.
class ActivityRevisionLine {
  const ActivityRevisionLine({
    required this.revisionNo,
    required this.changedAt,
    required this.changedBy,
    required this.field,
    required this.previousValue,
    required this.revisedValue,
    required this.reason,
    required this.newest,
  });

  final int revisionNo;
  final String changedAt;
  final String changedBy;
  final String field;
  final String previousValue;
  final String revisedValue;
  final String reason;
  final bool newest;

  String get revLabel => 'R$revisionNo';
}

/// POST `/api/activity-register/activities/{id}/delete`.
Map<String, dynamic> buildActivityRegisterDeleteBody(String reason) {
  return <String, dynamic>{'reason': reason.trim()};
}

class ActivityClearableRfi {
  const ActivityClearableRfi({
    required this.key,
    required this.source,
    required this.rfiId,
    required this.rfiNumber,
    required this.inspectionDate,
    required this.closedDate,
    required this.inspectedBy,
    required this.closedBy,
    required this.quantity,
    required this.remarks,
    required this.status,
    required this.otherActivities,
  });

  final String key;
  final String source;
  final int? rfiId;
  final String rfiNumber;
  final String inspectionDate;
  final String closedDate;
  final String inspectedBy;
  final String closedBy;
  final double quantity;
  final String remarks;
  final String status;
  final int otherActivities;

  String get displayName {
    final String sourceKey = source.trim().toUpperCase();
    if (sourceKey == 'MANUAL') {
      return 'Manual entries';
    }
    final String number = rfiNumber.trim();
    if (sourceKey == 'RFI_NOT_FOUND' || number.isEmpty) {
      final String id = rfiId?.toString() ?? key;
      return 'RFI $id (not found)';
    }
    return number;
  }
}

enum ActivityClearType { partial, full }

/// POST `/api/activity-register/activities/{id}/clear-actuals`.
///
/// Full clears send an empty [keys] list. Partial sends the selected keys.
Map<String, dynamic> buildActivityRegisterClearActualsBody({
  required ActivityClearType clearType,
  required List<String> keys,
  required String reason,
}) {
  final bool full = clearType == ActivityClearType.full;
  return <String, dynamic>{
    'clearType': full ? 'FULL' : 'PARTIAL',
    'keys': full
        ? <String>[]
        : keys
              .map((String key) => key.trim())
              .where((String key) => key.isNotEmpty)
              .toList(growable: false),
    'reason': reason.trim(),
  };
}

class ActivityEditDraft {
  const ActivityEditDraft({
    required this.unit,
    required this.scope,
    required this.expectedStart,
    required this.expectedFinish,
    required this.reason,
    required this.confirmUnitChange,
  });

  final String unit;
  final double scope;
  final String expectedStart;
  final String expectedFinish;
  final String reason;
  final bool confirmUnitChange;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'unit': unit,
      'scope': scope,
      'expectedStart': expectedStart,
      'expectedFinish': expectedFinish,
      'reason': reason,
      'confirmUnitChange': confirmUnitChange,
    };
  }
}

class ActivityRegisterListQuery {
  const ActivityRegisterListQuery({
    this.projectId = '',
    this.contractId = '',
    this.structureType = '',
    this.structure = '',
    this.search = '',
  });

  final String projectId;
  final String contractId;
  final String structureType;
  final String structure;
  final String search;

  bool get canLoad =>
      projectId.trim().isNotEmpty && contractId.trim().isNotEmpty;

  ActivityRegisterListQuery copyWith({
    String? projectId,
    String? contractId,
    String? structureType,
    String? structure,
    String? search,
  }) {
    return ActivityRegisterListQuery(
      projectId: projectId ?? this.projectId,
      contractId: contractId ?? this.contractId,
      structureType: structureType ?? this.structureType,
      structure: structure ?? this.structure,
      search: search ?? this.search,
    );
  }
}

class ActivityRegisterSnapshot {
  const ActivityRegisterSnapshot({
    this.permissions = ActivityRegisterPermissions.none,
    this.contracts = const <ActivityRegisterContract>[],
    this.structureTypes = const <ActivityRegisterOption>[],
    this.structures = const <ActivityRegisterOption>[],
    this.activities = const <ActivityRow>[],
    this.loaded = false,
  });

  static const ActivityRegisterSnapshot empty = ActivityRegisterSnapshot();

  final ActivityRegisterPermissions permissions;
  final List<ActivityRegisterContract> contracts;
  final List<ActivityRegisterOption> structureTypes;
  final List<ActivityRegisterOption> structures;
  final List<ActivityRow> activities;
  final bool loaded;

  List<ActivityRegisterOption> projectsFromContracts() {
    final Map<String, ActivityRegisterOption> byId =
        <String, ActivityRegisterOption>{};
    for (final ActivityRegisterContract row in contracts) {
      final String id = row.projectId.trim();
      if (id.isEmpty || byId.containsKey(id)) {
        continue;
      }
      byId[id] = ActivityRegisterOption(id: id, label: row.projectLabel);
    }
    final List<ActivityRegisterOption> out = byId.values.toList()
      ..sort(
        (ActivityRegisterOption a, ActivityRegisterOption b) =>
            a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );
    return out;
  }

  List<ActivityRegisterOption> contractsForProject(String projectId) {
    final String id = projectId.trim();
    final List<ActivityRegisterOption> out = <ActivityRegisterOption>[];
    for (final ActivityRegisterContract row in contracts) {
      if (id.isNotEmpty && row.projectId.trim() != id) {
        continue;
      }
      out.add(
        ActivityRegisterOption(id: row.contractId, label: row.contractLabel),
      );
    }
    out.sort(
      (ActivityRegisterOption a, ActivityRegisterOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return out;
  }

  ActivityRegisterSnapshot copyWith({
    ActivityRegisterPermissions? permissions,
    List<ActivityRegisterContract>? contracts,
    List<ActivityRegisterOption>? structureTypes,
    List<ActivityRegisterOption>? structures,
    List<ActivityRow>? activities,
    bool? loaded,
  }) {
    return ActivityRegisterSnapshot(
      permissions: permissions ?? this.permissions,
      contracts: contracts ?? this.contracts,
      structureTypes: structureTypes ?? this.structureTypes,
      structures: structures ?? this.structures,
      activities: activities ?? this.activities,
      loaded: loaded ?? this.loaded,
    );
  }
}

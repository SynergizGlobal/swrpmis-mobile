import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';

ActivityRegisterPermissions parseActivityRegisterPermissions(dynamic data) {
  final Map<String, dynamic>? root = _map(data);
  if (root == null) {
    return ActivityRegisterPermissions.none;
  }
  return ActivityRegisterPermissions(
    canView: _bool(root['canView']),
    canEdit: _bool(root['canEdit']),
    canDelete: _bool(root['canDelete']),
    canClearActuals: _bool(root['canClearActuals']),
  );
}

List<ActivityRegisterContract> parseActivityRegisterContracts(dynamic data) {
  final List<ActivityRegisterContract> out = <ActivityRegisterContract>[];
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final String contractId = _text(row['contractId']);
    if (contractId.isEmpty) {
      continue;
    }
    out.add(
      ActivityRegisterContract(
        contractId: contractId,
        contractShortName: _text(row['contractShortName']),
        projectId: _text(row['projectId']),
        projectName: _text(row['projectName']),
      ),
    );
  }
  return out;
}

/// `POST /ajax/getStructureTypesInActivitiesUpdate` — read `structure_type`,
/// skipping mostly-null rows.
List<ActivityRegisterOption> parseActivityRegisterStructureTypes(dynamic data) {
  final List<ActivityRegisterOption> out = <ActivityRegisterOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final String type = _text(row['structure_type']);
    if (type.isEmpty || !seen.add(type)) {
      continue;
    }
    out.add(ActivityRegisterOption(id: type, label: type));
  }
  return out;
}

/// `POST /ajax/getNewActivitiesUpdateStructures` — id from `structure_id`,
/// display from `strip_chart_structure_id_fk` (activities query uses display).
List<ActivityRegisterOption> parseActivityRegisterStructures(dynamic data) {
  final List<ActivityRegisterOption> out = <ActivityRegisterOption>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final String id = _text(row['structure_id']);
    final String label = _text(row['strip_chart_structure_id_fk']);
    if (id.isEmpty && label.isEmpty) {
      continue;
    }
    final String key = id.isNotEmpty ? id : label;
    if (!seen.add(key)) {
      continue;
    }
    out.add(
      ActivityRegisterOption(
        id: id.isNotEmpty ? id : label,
        label: label.isNotEmpty ? label : id,
      ),
    );
  }
  return out;
}

/// Query params for `GET /api/activity-register/activities`.
/// [structure] must be the structure **display name** when set (web behaviour).
Map<String, dynamic> buildActivityRegisterActivitiesQuery({
  required String contractId,
  String structureType = '',
  String structure = '',
}) {
  final Map<String, dynamic> query = <String, dynamic>{
    'contractId': contractId.trim(),
  };
  final String type = structureType.trim();
  final String structureName = structure.trim();
  if (type.isNotEmpty) {
    query['structureType'] = type;
  }
  if (structureName.isNotEmpty) {
    query['structure'] = structureName;
  }
  return query;
}

List<ActivityRow> parseActivityRegisterActivities(dynamic data) {
  final List<ActivityRow> out = <ActivityRow>[];
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final ActivityRow? activity = _activityFromJson(row);
    if (activity != null) {
      out.add(activity);
    }
  }
  return out;
}

ActivityRow parseActivityRegisterActivity(dynamic data) {
  final Map<String, dynamic>? root = _map(data);
  final Map<String, dynamic>? payload = root == null
      ? null
      : (_map(root['data']) ?? root);
  final ActivityRow? activity = payload == null
      ? null
      : _activityFromJson(payload);
  if (activity == null) {
    throw StateError('Activity details missing.');
  }
  return activity;
}

List<ActivityLinkedRfi> parseActivityRegisterLinkedRfis(dynamic data) {
  final List<ActivityLinkedRfi> out = <ActivityLinkedRfi>[];
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final int? rfiId = _int(row['rfiId']);
    if (rfiId == null) {
      continue;
    }
    out.add(
      ActivityLinkedRfi(
        rfiId: rfiId,
        rfiNumber: _text(row['rfiNumber']),
        inspectionDate: _text(row['inspectionDate']),
        closedDate: _text(row['closedDate']),
        inspectedBy: _text(row['inspectedBy']),
        closedBy: _text(row['closedBy']),
        quantity: _double(row['quantity']),
        remarks: _text(row['remarks']),
        status: _text(row['status']),
      ),
    );
  }
  return out;
}

List<ActivityRevision> parseActivityRegisterRevisions(dynamic data) {
  final List<ActivityRevision> out = <ActivityRevision>[];
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final int revisionNo = _int(row['revisionNo']) ?? 0;
    final List<ActivityRevisionChange> changes = <ActivityRevisionChange>[];
    for (final Map<String, dynamic> change in _listOfMaps(row['changes'])) {
      changes.add(
        ActivityRevisionChange(
          field: _text(change['field']),
          oldValue: _text(change['oldValue']),
          newValue: _text(change['newValue']),
        ),
      );
    }
    out.add(
      ActivityRevision(
        revisionNo: revisionNo,
        changedAt: _text(row['changedAt']),
        changedBy: _text(row['changedBy']),
        action: _text(row['action']),
        changes: changes,
        reason: _text(row['reason']),
      ),
    );
  }
  out.sort(
    (ActivityRevision a, ActivityRevision b) =>
        b.revisionNo.compareTo(a.revisionNo),
  );
  return out;
}

/// Newest [ActivityRevision.revisionNo] first, one line per change.
///
/// An empty `changes` list still yields one line so the revision is visible.
/// CREATE with no changes uses the field label "Initial Creation".
List<ActivityRevisionLine> flattenActivityRegisterRevisions(
  List<ActivityRevision> revisions,
) {
  final List<ActivityRevision> sorted = List<ActivityRevision>.of(revisions)
    ..sort(
      (ActivityRevision a, ActivityRevision b) =>
          b.revisionNo.compareTo(a.revisionNo),
    );
  final int? newestNo = sorted.isEmpty ? null : sorted.first.revisionNo;
  final List<ActivityRevisionLine> lines = <ActivityRevisionLine>[];
  for (final ActivityRevision revision in sorted) {
    final List<ActivityRevisionChange> changes = revision.changes.isEmpty
        ? <ActivityRevisionChange>[
            ActivityRevisionChange(
              field: revision.action.trim().toUpperCase() == 'CREATE'
                  ? 'Initial Creation'
                  : '',
              oldValue: '',
              newValue: '',
            ),
          ]
        : revision.changes;
    final bool newest = revision.revisionNo == newestNo;
    for (final ActivityRevisionChange change in changes) {
      lines.add(
        ActivityRevisionLine(
          revisionNo: revision.revisionNo,
          changedAt: revision.changedAt,
          changedBy: revision.changedBy,
          field: change.field,
          previousValue: change.oldValue,
          revisedValue: change.newValue,
          reason: revision.reason,
          newest: newest,
        ),
      );
    }
  }
  return lines;
}

List<String> parseActivityRegisterUnits(dynamic data) {
  if (data is List) {
    final List<String> out = <String>[];
    for (final dynamic item in data) {
      final String text = _text(item);
      if (text.isNotEmpty && !out.contains(text)) {
        out.add(text);
      }
    }
    return out;
  }
  final Map<String, dynamic>? root = _map(data);
  if (root == null) {
    return const <String>[];
  }
  return parseActivityRegisterUnits(
    root['data'] ?? root['units'] ?? root['items'],
  );
}

List<ActivityClearableRfi> parseActivityRegisterClearableRfis(dynamic data) {
  final List<ActivityClearableRfi> out = <ActivityClearableRfi>[];
  for (final Map<String, dynamic> row in _listOfMaps(data)) {
    final String key = _text(row['key']);
    if (key.isEmpty) {
      continue;
    }
    out.add(
      ActivityClearableRfi(
        key: key,
        source: _text(row['source']),
        rfiId: _int(row['rfiId']),
        rfiNumber: _text(row['rfiNumber']),
        inspectionDate: _text(row['inspectionDate']),
        closedDate: _text(row['closedDate']),
        inspectedBy: _text(row['inspectedBy']),
        closedBy: _text(row['closedBy']),
        quantity: _double(row['quantity']) ?? 0,
        remarks: _text(row['remarks']),
        status: _text(row['status']),
        otherActivities: _int(row['otherActivities']) ?? 0,
      ),
    );
  }
  return out;
}

String parseActivityRegisterMessage(dynamic data, {String fallback = 'Done'}) {
  final Map<String, dynamic>? root = _map(data);
  if (root != null) {
    final String message = _text(root['message']);
    if (message.isNotEmpty) {
      return message;
    }
  }
  final String text = _text(data);
  if (text.isNotEmpty) {
    return text;
  }
  return fallback;
}

ActivityRow? _activityFromJson(Map<String, dynamic> json) {
  final int? activityId = _int(json['activityId']);
  if (activityId == null) {
    return null;
  }
  return ActivityRow(
    activityId: activityId,
    taskCode: _text(json['taskCode']),
    component: _text(json['component']),
    componentId: _text(json['componentId']),
    activityName: _text(json['activityName']),
    unit: _text(json['unit']),
    scope: _double(json['scope']),
    completed: _double(json['completed']) ?? 0,
    weightage: _double(json['weightage']),
    baselineStart: _text(json['baselineStart']),
    baselineFinish: _text(json['baselineFinish']),
    expectedStart: _text(json['expectedStart']),
    expectedFinish: _text(json['expectedFinish']),
    actualStart: _text(json['actualStart']),
    actualFinish: _text(json['actualFinish']),
    lastUpdatedOn: _text(json['lastUpdatedOn']),
    status: _text(json['status']),
    progressCount: _int(json['progressCount']) ?? 0,
    structureType: _text(json['structureType']),
    structure: _text(json['structure']),
  );
}

List<Map<String, dynamic>> _listOfMaps(dynamic raw) {
  if (raw is List) {
    return <Map<String, dynamic>>[
      for (final dynamic item in raw)
        if (_map(item) case final Map<String, dynamic> map) map,
    ];
  }
  final Map<String, dynamic>? root = _map(raw);
  if (root == null) {
    return const <Map<String, dynamic>>[];
  }
  final dynamic nested =
      root['data'] ?? root['items'] ?? root['results'] ?? root['content'];
  if (nested is List) {
    return _listOfMaps(nested);
  }
  return const <Map<String, dynamic>>[];
}

Map<String, dynamic>? _map(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map(
      (dynamic key, dynamic value) =>
          MapEntry<String, dynamic>(key.toString(), value),
    );
  }
  return null;
}

String _text(dynamic value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

int? _int(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(_text(value));
}

double? _double(dynamic value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(_text(value));
}

bool _bool(dynamic value) {
  if (value is bool) {
    return value;
  }
  final String text = _text(value).toLowerCase();
  return text == 'true' || text == 'yes' || text == '1';
}

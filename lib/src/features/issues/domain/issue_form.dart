import 'dart:convert';

import 'package:intl/intl.dart';

class IssueFormOption {
  const IssueFormOption({
    required this.id,
    required this.label,
    this.projectId = '',
    this.contractId = '',
    this.categoryId = '',
    this.structureId = '',
    this.departmentId = '',
    this.contractTypeFk = '',
    this.issuesRelatedTo = '',
  });

  final String id;
  final String label;
  final String projectId;
  final String contractId;
  final String categoryId;
  final String structureId;
  final String departmentId;
  final String contractTypeFk;
  final String issuesRelatedTo;
}

class IssueStructureItem {
  const IssueStructureItem({
    required this.structureId,
    required this.structure,
  });

  final String structureId;
  final String structure;

  String get displayLabel =>
      structure.trim().isNotEmpty ? structure.trim() : structureId.trim();
}

class IssueComponentItem {
  const IssueComponentItem({
    required this.structureId,
    required this.component,
    this.structure = '',
  });

  final String structureId;
  final String component;
  final String structure;

  String get key => '${structureId.trim()}|${component.trim()}';

  String get label {
    final String s = structure.trim();
    final String c = component.trim();
    if (s.isNotEmpty && c.isNotEmpty) {
      return '$s - $c';
    }
    return c.isNotEmpty ? c : s;
  }

  Map<String, String> toPayloadJson() {
    return <String, String>{
      'structure_id': structureId,
      'component': component,
    };
  }
}

class IssueFileItem {
  const IssueFileItem({
    required this.issueFileId,
    required this.fileName,
    required this.issueFileTypeFk,
  });

  final String issueFileId;
  final String fileName;
  final String issueFileTypeFk;
}

class IssueActionTaken {
  const IssueActionTaken({
    required this.userName,
    required this.createdDate,
    required this.comment,
  });

  final String userName;
  final String createdDate;
  final String comment;
}

class IssueFormMaster {
  const IssueFormMaster({
    this.projects = const <IssueFormOption>[],
    this.contracts = const <IssueFormOption>[],
    this.statuses = const <IssueFormOption>[],
    this.priorities = const <IssueFormOption>[],
    this.categories = const <IssueFormOption>[],
    this.titles = const <IssueFormOption>[],
    this.departments = const <IssueFormOption>[],
    this.railways = const <IssueFormOption>[],
    this.reportedBy = const <IssueFormOption>[],
    this.responsiblePersons = const <IssueFormOption>[],
    this.escalatedTo = const <IssueFormOption>[],
    this.otherOrganizations = const <IssueFormOption>[],
    this.fileTypes = const <IssueFormOption>[],
    this.structures = const <IssueFormOption>[],
    this.components = const <IssueFormOption>[],
    this.hods = const <IssueFormOption>[],
    this.actionTakens = const <IssueActionTaken>[],
    this.extras = const <String, List<IssueFormOption>>{},
  });

  static const IssueFormMaster empty = IssueFormMaster();

  final List<IssueFormOption> projects;
  final List<IssueFormOption> contracts;
  final List<IssueFormOption> statuses;
  final List<IssueFormOption> priorities;
  final List<IssueFormOption> categories;
  final List<IssueFormOption> titles;
  final List<IssueFormOption> departments;
  final List<IssueFormOption> railways;
  final List<IssueFormOption> reportedBy;
  final List<IssueFormOption> responsiblePersons;
  final List<IssueFormOption> escalatedTo;
  final List<IssueFormOption> otherOrganizations;
  final List<IssueFormOption> fileTypes;
  final List<IssueFormOption> structures;
  final List<IssueFormOption> components;
  final List<IssueFormOption> hods;
  final List<IssueActionTaken> actionTakens;

  /// Catalog lists from the payload that are not one of the named fields above.
  final Map<String, List<IssueFormOption>> extras;
}

class IssueDetail {
  const IssueDetail({
    this.issueId = '',
    this.projectIdFk = '',
    this.projectName = '',
    this.contractIdFk = '',
    this.contractShortName = '',
    this.title = '',
    this.description = '',
    this.date = '',
    this.location = '',
    this.impactedChainageFrom = '',
    this.impactedChainageTo = '',
    this.priorityFk = '',
    this.categoryFk = '',
    this.statusFk = '',
    this.existingStatusFk = '',
    this.reportedBy = '',
    this.reportedByUserId = '',
    this.responsiblePerson = '',
    this.responsiblePersonUserId = '',
    this.departmentFk = '',
    this.zonalRailwayFk = '',
    this.otherOrganization = '',
    this.otherOrgResponsiblePersonName = '',
    this.otherOrgResponsiblePersonDesignation = '',
    this.structure = '',
    this.component = '',
    this.correctiveMeasure = '',
    this.escalatedTo = '',
    this.escalatedToUserId = '',
    this.assignedDate = '',
    this.resolvedDate = '',
    this.escalationDate = '',
    this.remarks = '',
    this.hodUserId = '',
    this.modifiedBy = '',
    this.modifiedDate = '',
    this.readonlyForm = false,
    this.canVerify = false,
    this.verifiedBy = '',
    this.verifiedByName = '',
    this.verifiedDate = '',
    this.verificationRemarks = '',
    this.structureTypes = const <String>[],
    this.structures = const <IssueStructureItem>[],
    this.components = const <IssueComponentItem>[],
    this.files = const <IssueFileItem>[],
    this.additional = const <String, String>{},
  });

  static const IssueDetail empty = IssueDetail();

  final String issueId;
  final String projectIdFk;
  final String projectName;
  final String contractIdFk;
  final String contractShortName;
  final String title;
  final String description;
  final String date;
  final String location;
  final String impactedChainageFrom;
  final String impactedChainageTo;
  final String priorityFk;
  final String categoryFk;
  final String statusFk;
  final String existingStatusFk;
  final String reportedBy;
  final String reportedByUserId;
  final String responsiblePerson;
  final String responsiblePersonUserId;
  final String departmentFk;
  final String zonalRailwayFk;
  final String otherOrganization;
  final String otherOrgResponsiblePersonName;
  final String otherOrgResponsiblePersonDesignation;
  final String structure;
  final String component;
  final String correctiveMeasure;
  final String escalatedTo;
  final String escalatedToUserId;
  final String assignedDate;
  final String resolvedDate;
  final String escalationDate;
  final String remarks;
  final String hodUserId;
  final String modifiedBy;
  final String modifiedDate;
  final bool readonlyForm;
  final bool canVerify;
  final String verifiedBy;
  final String verifiedByName;
  final String verifiedDate;
  final String verificationRemarks;
  final List<String> structureTypes;
  final List<IssueStructureItem> structures;
  final List<IssueComponentItem> components;
  final List<IssueFileItem> files;

  /// Other scalar values from the detail payload, so unknown keys are kept.
  final Map<String, String> additional;
}

String formatIssueReportedBy({
  required String userName,
  required String designation,
}) {
  final String name = userName.trim();
  final String desig = designation.trim();
  if (name.isEmpty) {
    return desig;
  }
  return '$name - $desig'.trimRight();
}

bool isIssueSystemStatus(String status) {
  final String normalized = status.trim().toLowerCase();
  return normalized == 'to be verified' || normalized == 'rejected';
}

List<IssueFormOption> filterEditableIssueStatuses(
  List<IssueFormOption> statuses,
) {
  return statuses
      .where(
        (IssueFormOption option) =>
            !isIssueSystemStatus(option.id) &&
            !isIssueSystemStatus(option.label),
      )
      .toList(growable: false);
}

DateTime? parseIssueApiDate(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return null;
  }
  if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)) {
    final DateTime? iso = DateTime.tryParse(text);
    if (iso != null) {
      return DateTime(iso.year, iso.month, iso.day);
    }
  }
  for (final String pattern in const <String>[
    'yyyy-MM-dd',
    'dd-MM-yyyy',
    'dd/MM/yyyy',
  ]) {
    try {
      final DateTime date = DateFormat(pattern).parseStrict(text);
      return DateTime(date.year, date.month, date.day);
    } on FormatException {
      continue;
    }
  }
  final RegExpMatch? monthTextMatch = RegExp(
    r'^(\d{1,2})-([A-Za-z]{3})-(\d{2}|\d{4})$',
  ).firstMatch(text);
  if (monthTextMatch != null) {
    final String day = monthTextMatch.group(1)!.padLeft(2, '0');
    final String monthRaw = monthTextMatch.group(2)!;
    final String month =
        monthRaw[0].toUpperCase() + monthRaw.substring(1).toLowerCase();
    final String year = monthTextMatch.group(3)!;
    final String normalized = '$day-$month-$year';
    final String pattern = year.length == 2 ? 'dd-MMM-yy' : 'dd-MMM-yyyy';
    try {
      final DateTime date = DateFormat(
        pattern,
        'en_US',
      ).parseStrict(normalized);
      return DateTime(date.year, date.month, date.day);
    } on FormatException {
      return null;
    }
  }
  return null;
}

String formatIssueApiDate(DateTime? date) {
  if (date == null) {
    return '';
  }
  return DateFormat('yyyy-MM-dd').format(date);
}

String formatIssueDisplayDate(DateTime? date) {
  if (date == null) {
    return '';
  }
  return DateFormat('dd-MM-yyyy').format(date);
}

/// Scalar multipart fields for `/issue/add-issue` and `/issue/update-issue`.
///
/// Matches the live web FormData key set (including empty-string values).
/// Callers add `structure_types_json`, `structure_ids_json`, `components_json`,
/// and `files_json` separately. Update also requires [issueId] / [statusFk];
/// [responsiblePerson] / [escalatedTo] are omitted when empty (web Raised
/// updates do not post those keys).
Map<String, String> buildIssueMutationScalarFields({
  required String contractIdFk,
  required String projectIdFk,
  required String impactedChainageFrom,
  required String impactedChainageTo,
  required String categoryFk,
  required String title,
  required String priorityFk,
  required String description,
  required String correctiveMeasure,
  required String date,
  required String location,
  required String otherOrganization,
  required String zonalRailwayFk,
  required String otherOrgResponsiblePersonName,
  required String otherOrgResponsiblePersonDesignation,
  required String reportedBy,
  required String assignedDate,
  required String resolvedDate,
  required String escalationDate,
  String issueId = '',
  String statusFk = '',
  String responsiblePerson = '',
  String escalatedTo = '',
}) {
  final Map<String, String> fields = <String, String>{
    if (issueId.trim().isNotEmpty) 'issue_id': issueId.trim(),
    if (statusFk.trim().isNotEmpty) 'status_fk': statusFk.trim(),
    'contract_id_fk': contractIdFk,
    'project_id_fk': projectIdFk,
    'impacted_chainage_from': impactedChainageFrom,
    'impacted_chainage_to': impactedChainageTo,
    'category_fk': categoryFk,
    'title': title,
    'priority_fk': priorityFk,
    'description': description,
    'corrective_measure': correctiveMeasure,
    'date': date,
    'location': location,
    'other_organization': otherOrganization,
    'zonal_railway_fk': zonalRailwayFk,
    'other_org_resposible_person_name': otherOrgResponsiblePersonName,
    'other_org_resposible_person_designation':
        otherOrgResponsiblePersonDesignation,
    'reported_by': reportedBy,
    'assigned_date': assignedDate,
    'resolved_date': resolvedDate,
    'escalation_date': escalationDate,
  };
  final String responsible = responsiblePerson.trim();
  if (responsible.isNotEmpty) {
    fields['responsible_person'] = responsible;
  }
  final String escalated = escalatedTo.trim();
  if (escalated.isNotEmpty) {
    fields['escalated_to'] = escalated;
  }
  return fields;
}

IssueFormMaster parseIssueFormMaster(dynamic data) {
  final Map<String, dynamic> root = _masterMap(data);
  final Set<String> used = <String>{};

  List<IssueFormOption> take(
    List<String> keys,
    IssueFormOption? Function(dynamic row) read,
  ) {
    final String? found = _findKey(root, keys);
    if (found != null) {
      used.add(found);
    }
    return _readList(found == null ? const <dynamic>[] : root[found], read);
  }

  final List<IssueFormOption> projects = take(
    const <String>['projectsList', 'projectList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['project_id_fk', 'project_id', 'projectId'],
      labelKeys: const <String>['project_name', 'projectName', 'name'],
    ),
  );
  final List<IssueFormOption> contracts = take(
    const <String>['contractsList', 'contractList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['contract_id_fk', 'contract_id'],
      labelKeys: const <String>[
        'contract_short_name',
        'contract_name',
        'contract_code',
      ],
    ),
  );
  final List<IssueFormOption> statuses = take(
    const <String>['issuesStatusList', 'statusList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['status_fk', 'status', 'id'],
      labelKeys: const <String>['status', 'status_name'],
    ),
  );
  final List<IssueFormOption> priorities = take(
    const <String>['issuesPriorityList', 'priorityList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['priority_fk', 'priority', 'id'],
      labelKeys: const <String>['priority', 'priority_name'],
    ),
  );
  final List<IssueFormOption> categories = take(
    const <String>['issuesCategoryList', 'categoryList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['category_fk', 'category', 'id'],
      labelKeys: const <String>['category', 'category_name'],
    ),
  );
  final List<IssueFormOption> titles = take(
    const <String>['issueTitlesList', 'titlesList', 'titleList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>[
        'short_description',
        'title',
        'issue_title_fk',
        'title_fk',
        'id',
      ],
      labelKeys: const <String>['short_description', 'title'],
    ),
  );
  final List<IssueFormOption> departments = take(
    const <String>['departmentList', 'departmentsList'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['department_fk', 'department_id'],
      labelKeys: const <String>['department_name', 'department'],
    ),
  );
  final List<IssueFormOption> railways = take(
    const <String>['railwayList', 'railways'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['railway_id', 'railway_id_fk', 'zonal_railway_fk'],
      labelKeys: const <String>['railway_name', 'railway'],
    ),
  );
  final List<IssueFormOption> reportedBy = take(
    const <String>['reportedByList', 'reported_by_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['reported_by_user_id', 'reported_by'],
      labelKeys: const <String>[
        'user_name',
        'reported_by',
        'reported_by_designation',
      ],
      joinLabels: true,
    ),
  );
  final List<IssueFormOption> responsiblePersons = take(
    const <String>['responsiblePersonList', 'responsible_person_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>[
        'responsible_person_user_id',
        'responsible_person',
      ],
      labelKeys: const <String>[
        'responsible_person',
        'responsible_person_designation',
      ],
      joinLabels: true,
    ),
  );
  final List<IssueFormOption> escalatedTo = take(
    const <String>['escalatedToList', 'escalated_to_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['escalated_to_user_id', 'user_name'],
      labelKeys: const <String>['user_name', 'escalated_to_designation'],
      joinLabels: true,
    ),
  );
  final List<IssueFormOption> otherOrganizations = take(
    const <String>['otherOrganizations', 'other_organizations'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['other_organization_fk', 'other_organization'],
      labelKeys: const <String>['other_organization', 'organization_name'],
    ),
  );
  final List<IssueFormOption> fileTypes = take(
    const <String>['issueFileTypes', 'issue_file_types'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['issue_file_type_fk', 'issue_file_type'],
      labelKeys: const <String>['issue_file_type'],
    ),
  );
  final List<IssueFormOption> structures = take(
    const <String>['structures', 'structureList', 'structure_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['structure_id', 'structure_fk', 'structure'],
      labelKeys: const <String>['structure', 'structure_name'],
    ),
  );
  List<IssueFormOption> components = take(
    const <String>['components', 'componentList', 'component_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['component_id', 'component_fk', 'component'],
      labelKeys: const <String>['component', 'component_name'],
    ),
  );
  List<IssueFormOption> hods = take(
    const <String>['hodList', 'hods', 'issuesHodList', 'hod_list'],
    (dynamic row) => _record(
      row,
      idKeys: const <String>['hod_user_id_fk', 'hod', 'user_id'],
      labelKeys: const <String>['user_name', 'hod_name', 'designation'],
      joinLabels: true,
    ),
  );

  final String? actionKey = _findKey(root, const <String>[
    'actionTakens',
    'action_takens',
    'historyList',
  ]);
  final List<IssueActionTaken> actionTakens = <IssueActionTaken>[];
  if (actionKey != null) {
    used.add(actionKey);
    final dynamic rawActions = root[actionKey];
    if (rawActions is List) {
      for (final dynamic item in rawActions) {
        if (item is! Map) {
          continue;
        }
        final Map<String, dynamic> map = _asMap(item);
        final String userName = _pick(map, const <String>[
          'user_name',
          'modified_by',
        ]);
        final String createdDate = _pick(map, const <String>[
          'created_date',
          'modified_date',
        ]);
        final String comment = _pick(map, const <String>[
          'comment',
          'comments',
          'action',
        ]);
        if (userName.isEmpty && createdDate.isEmpty && comment.isEmpty) {
          continue;
        }
        actionTakens.add(
          IssueActionTaken(
            userName: userName,
            createdDate: createdDate,
            comment: comment,
          ),
        );
      }
    }
  }

  final Map<String, List<IssueFormOption>> extras =
      <String, List<IssueFormOption>>{};
  for (final MapEntry<String, dynamic> entry in root.entries) {
    if (used.contains(entry.key) || entry.value is! List) {
      continue;
    }
    final List<IssueFormOption> options = _readList(
      entry.value,
      _genericOption,
    );
    if (options.isEmpty) {
      continue;
    }
    extras[entry.key] = options;
  }
  if (hods.isEmpty) {
    hods = _pull(extras, const <String>['hod']);
  }
  if (components.isEmpty) {
    components = _pull(extras, const <String>['component']);
  }

  return IssueFormMaster(
    projects: projects,
    contracts: contracts,
    statuses: statuses,
    priorities: priorities,
    categories: categories,
    titles: titles,
    departments: departments,
    railways: railways,
    reportedBy: reportedBy,
    responsiblePersons: responsiblePersons,
    escalatedTo: escalatedTo,
    otherOrganizations: otherOrganizations,
    fileTypes: fileTypes,
    structures: structures,
    components: components,
    hods: hods,
    actionTakens: List<IssueActionTaken>.unmodifiable(actionTakens),
    extras: Map<String, List<IssueFormOption>>.unmodifiable(extras),
  );
}

List<IssueFormOption> parseIssueFormContractsList(dynamic data) {
  return _readList(
    _extractList(data),
    (dynamic row) => _record(
      row,
      idKeys: const <String>['contract_id_fk', 'contract_id'],
      labelKeys: const <String>[
        'contract_short_name',
        'contract_name',
        'contract_code',
      ],
    ),
  );
}

List<String> parseIssueStructureTypesList(dynamic data) {
  final Set<String> unique = <String>{};
  for (final dynamic row in _extractList(data)) {
    if (row is Map) {
      final Map<String, dynamic> map = _asMap(row);
      final String val = _pick(map, const <String>[
        'structure_type',
        'structure_type_fk',
        'structureType',
        'name',
      ]);
      if (val.isNotEmpty) {
        unique.add(val);
      }
    } else {
      final String val = _scalar(row);
      if (val.isNotEmpty) {
        unique.add(val);
      }
    }
  }
  return unique.toList(growable: false);
}

List<IssueStructureItem> parseIssueStructuresList(dynamic data) {
  final Map<String, IssueStructureItem> unique = <String, IssueStructureItem>{};
  for (final dynamic row in _extractList(data)) {
    if (row is! Map) {
      final String val = _scalar(row);
      if (val.isNotEmpty) {
        unique.putIfAbsent(
          val,
          () => IssueStructureItem(structureId: val, structure: val),
        );
      }
      continue;
    }
    final Map<String, dynamic> map = _asMap(row);
    String id = _pick(map, const <String>[
      'structure_id',
      'structure_id_fk',
      'structure_fk',
      'id',
      'structure',
    ]);
    String structure = _pick(map, const <String>[
      'structure',
      'structure_name',
      'structure_id',
    ]);
    if (id.isEmpty) {
      id = structure;
    }
    if (structure.isEmpty) {
      structure = id;
    }
    if (id.isEmpty) {
      continue;
    }
    unique.putIfAbsent(
      id,
      () => IssueStructureItem(structureId: id, structure: structure),
    );
  }
  return unique.values.toList(growable: false);
}

List<IssueComponentItem> parseIssueComponentsList(dynamic data) {
  final Map<String, IssueComponentItem> unique = <String, IssueComponentItem>{};
  for (final dynamic row in _extractList(data)) {
    if (row is! Map) {
      final String comp = _scalar(row);
      if (comp.isNotEmpty) {
        final IssueComponentItem item = IssueComponentItem(
          structureId: '',
          component: comp,
        );
        unique.putIfAbsent(item.key, () => item);
      }
      continue;
    }
    final Map<String, dynamic> map = _asMap(row);
    final String structureId = _pick(map, const <String>[
      'structure_id',
      'structure_id_fk',
      'structure_fk',
    ]);
    final String component = _pick(map, const <String>[
      'component',
      'component_name',
      'component_fk',
    ]);
    final String structure = _pick(map, const <String>[
      'structure',
      'structure_name',
    ]);
    if (component.isEmpty) {
      continue;
    }
    final IssueComponentItem item = IssueComponentItem(
      structureId: structureId,
      component: component,
      structure: structure,
    );
    unique.putIfAbsent(item.key, () => item);
  }
  return unique.values.toList(growable: false);
}

List<IssueFormOption> parseIssueCategoriesList(dynamic data) {
  return _readList(
    _extractList(data),
    (dynamic row) => _record(
      row,
      idKeys: const <String>['category_fk', 'category', 'id'],
      labelKeys: const <String>['category', 'category_name'],
    ),
  );
}

List<IssueFormOption> parseIssueTitlesList(dynamic data) {
  return _readList(
    _extractList(data),
    (dynamic row) => _record(
      row,
      idKeys: const <String>[
        'short_description',
        'title',
        'issue_title_fk',
        'title_fk',
        'id',
      ],
      labelKeys: const <String>['short_description', 'title'],
    ),
  );
}

IssueDetail parseIssueDetail(dynamic data) {
  final Map<String, dynamic>? json = _issueMap(data);
  if (json == null) {
    return IssueDetail.empty;
  }
  const Set<String> known = <String>{
    'issue_id',
    'project_id_fk',
    'project_id',
    'project_name',
    'contract_id_fk',
    'contract_short_name',
    'title',
    'short_description',
    'description',
    'date',
    'location',
    'impacted_chainage_from',
    'impacted_chainage_to',
    'priority_fk',
    'priority',
    'category_fk',
    'category',
    'status_fk',
    'status',
    'existing_status_fk',
    'reported_by',
    'reported_by_user_id',
    'responsible_person',
    'responsible_person_user_id',
    'department_fk',
    'zonal_railway_fk',
    'railway_id',
    'other_organization',
    'other_org_resposible_person_name',
    'other_org_resposible_person_designation',
    'structure',
    'component',
    'corrective_measure',
    'escalated_to',
    'escalated_to_user_id',
    'assigned_date',
    'resolved_date',
    'escalation_date',
    'escalated_date',
    'remarks',
    'hod_user_id_fk',
    'hod',
    'modified_by',
    'modified_date',
    'readonlyForm',
    'canVerify',
    'verified_by',
    'verified_by_name',
    'verified_date',
    'verification_remarks',
    'issueStructureTypesList',
    'issueStructuresList',
    'issueComponentsList',
    'issueFilesList',
  };
  final Map<String, String> additional = <String, String>{};
  json.forEach((String key, dynamic value) {
    if (known.contains(key) || value is Map || value is List) {
      return;
    }
    final String text = _scalar(value);
    if (text.isEmpty) {
      return;
    }
    additional[key] = text;
  });

  final List<String> structureTypes = parseIssueStructureTypesList(
    json['issueStructureTypesList'],
  );
  final List<IssueStructureItem> structures = parseIssueStructuresList(
    json['issueStructuresList'],
  );
  final List<IssueComponentItem> components = parseIssueComponentsList(
    json['issueComponentsList'],
  );
  final List<IssueFileItem> files = _parseIssueFiles(json['issueFilesList']);

  return IssueDetail(
    issueId: _pick(json, const <String>['issue_id']),
    projectIdFk: _pick(json, const <String>['project_id_fk', 'project_id']),
    projectName: _pick(json, const <String>['project_name']),
    contractIdFk: _pick(json, const <String>['contract_id_fk']),
    contractShortName: _pick(json, const <String>[
      'contract_short_name',
      'contract_name',
    ]),
    title: _pick(json, const <String>['title', 'short_description']),
    description: _pick(json, const <String>['description']),
    date: _pick(json, const <String>['date']),
    location: _pick(json, const <String>['location']),
    impactedChainageFrom: _pick(json, const <String>['impacted_chainage_from']),
    impactedChainageTo: _pick(json, const <String>['impacted_chainage_to']),
    priorityFk: _pick(json, const <String>['priority_fk', 'priority']),
    categoryFk: _pick(json, const <String>['category_fk', 'category']),
    statusFk: _pick(json, const <String>['status_fk', 'status']),
    existingStatusFk: _pick(json, const <String>['existing_status_fk']),
    reportedBy: _pick(json, const <String>['reported_by']),
    reportedByUserId: _pick(json, const <String>['reported_by_user_id']),
    responsiblePerson: _pick(json, const <String>['responsible_person']),
    responsiblePersonUserId: _pick(json, const <String>[
      'responsible_person_user_id',
    ]),
    departmentFk: _pick(json, const <String>['department_fk']),
    zonalRailwayFk: _pick(json, const <String>[
      'zonal_railway_fk',
      'railway_id',
    ]),
    otherOrganization: _pick(json, const <String>['other_organization']),
    otherOrgResponsiblePersonName: _pick(json, const <String>[
      'other_org_resposible_person_name',
    ]),
    otherOrgResponsiblePersonDesignation: _pick(json, const <String>[
      'other_org_resposible_person_designation',
    ]),
    structure: _pick(json, const <String>['structure']),
    component: _pick(json, const <String>['component']),
    correctiveMeasure: _pick(json, const <String>['corrective_measure']),
    escalatedTo: _pick(json, const <String>['escalated_to']),
    escalatedToUserId: _pick(json, const <String>['escalated_to_user_id']),
    assignedDate: _pick(json, const <String>['assigned_date']),
    resolvedDate: _pick(json, const <String>['resolved_date']),
    escalationDate: _pick(json, const <String>[
      'escalation_date',
      'escalated_date',
    ]),
    remarks: _pick(json, const <String>['remarks']),
    hodUserId: _pick(json, const <String>['hod_user_id_fk', 'hod']),
    modifiedBy: _pick(json, const <String>['modified_by']),
    modifiedDate: _pick(json, const <String>['modified_date']),
    readonlyForm: _boolValue(json['readonlyForm'] ?? json['readonly_form']),
    canVerify: _boolValue(json['canVerify'] ?? json['can_verify']),
    verifiedBy: _pick(json, const <String>['verified_by']),
    verifiedByName: _pick(json, const <String>['verified_by_name']),
    verifiedDate: _pick(json, const <String>['verified_date']),
    verificationRemarks: _pick(json, const <String>['verification_remarks']),
    structureTypes: List<String>.unmodifiable(structureTypes),
    structures: List<IssueStructureItem>.unmodifiable(structures),
    components: List<IssueComponentItem>.unmodifiable(components),
    files: List<IssueFileItem>.unmodifiable(files),
    additional: Map<String, String>.unmodifiable(additional),
  );
}

List<IssueFileItem> _parseIssueFiles(dynamic raw) {
  if (raw is! List) {
    return const <IssueFileItem>[];
  }
  final List<IssueFileItem> files = <IssueFileItem>[];
  for (final dynamic item in raw) {
    if (item is! Map) {
      continue;
    }
    final Map<String, dynamic> map = _asMap(item);
    final String fileId = _pick(map, const <String>['issue_file_id', 'id']);
    final String fileName = _pick(map, const <String>['file_name', 'fileName']);
    final String fileType = _pick(map, const <String>[
      'issue_file_type_fk',
      'issue_file_type',
    ]);
    if (fileId.isEmpty && fileName.isEmpty) {
      continue;
    }
    files.add(
      IssueFileItem(
        issueFileId: fileId,
        fileName: fileName,
        issueFileTypeFk: fileType,
      ),
    );
  }
  return files;
}

List<IssueFormOption> issueContractsForProject(
  List<IssueFormOption> contracts,
  String projectId,
) {
  if (projectId.isEmpty) {
    return const <IssueFormOption>[];
  }
  return contracts
      .where((IssueFormOption option) => option.projectId == projectId)
      .toList(growable: false);
}

List<IssueFormOption> issueStructuresForContract(
  List<IssueFormOption> structures,
  String contractId,
) {
  if (contractId.isEmpty) {
    return const <IssueFormOption>[];
  }
  final bool linked = structures.any(
    (IssueFormOption option) => option.contractId.isNotEmpty,
  );
  if (!linked) {
    return structures;
  }
  return structures
      .where((IssueFormOption option) => option.contractId == contractId)
      .toList(growable: false);
}

List<IssueFormOption> issueTitlesForCategory(
  List<IssueFormOption> titles, {
  required String categoryId,
  String categoryLabel = '',
}) {
  final bool linked = titles.any(
    (IssueFormOption option) => option.categoryId.isNotEmpty,
  );
  if (!linked) {
    return titles;
  }
  if (categoryId.isEmpty && categoryLabel.isEmpty) {
    return const <IssueFormOption>[];
  }
  return titles
      .where(
        (IssueFormOption option) =>
            option.categoryId == categoryId ||
            (categoryLabel.isNotEmpty && option.categoryId == categoryLabel),
      )
      .toList(growable: false);
}

List<IssueFormOption> issuePeopleForContract(
  List<IssueFormOption> people,
  String contractId,
) {
  final bool linked = people.any(
    (IssueFormOption option) => option.contractId.isNotEmpty,
  );
  if (!linked) {
    return people;
  }
  if (contractId.isEmpty) {
    return people
        .where((IssueFormOption option) => option.contractId.isEmpty)
        .toList(growable: false);
  }
  return people
      .where(
        (IssueFormOption option) =>
            option.contractId.isEmpty || option.contractId == contractId,
      )
      .toList(growable: false);
}

List<IssueFormOption> issueComponentsFor(
  List<IssueFormOption> components, {
  required String contractId,
  required String structureId,
}) {
  if (components.isEmpty) {
    return const <IssueFormOption>[];
  }
  final bool byStructure = components.any(
    (IssueFormOption option) => option.structureId.isNotEmpty,
  );
  final bool byContract = components.any(
    (IssueFormOption option) => option.contractId.isNotEmpty,
  );
  if (byStructure && structureId.isEmpty) {
    return const <IssueFormOption>[];
  }
  if (!byStructure && byContract && contractId.isEmpty) {
    return const <IssueFormOption>[];
  }
  if (!byStructure && !byContract) {
    return contractId.isEmpty ? const <IssueFormOption>[] : components;
  }
  return components
      .where((IssueFormOption option) {
        if (byStructure &&
            option.structureId.isNotEmpty &&
            option.structureId != structureId) {
          return false;
        }
        if (byContract &&
            option.contractId.isNotEmpty &&
            option.contractId != contractId) {
          return false;
        }
        return true;
      })
      .toList(growable: false);
}

List<dynamic> _extractList(dynamic data) {
  if (data is List) {
    return data;
  }
  if (data is Map) {
    final Map<String, dynamic> map = _asMap(data);
    for (final String key in const <String>[
      'data',
      'result',
      'content',
      'list',
      'records',
      'body',
    ]) {
      final dynamic nested = map[key];
      if (nested is List) {
        return nested;
      }
    }
  }
  return const <dynamic>[];
}

bool _boolValue(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  final String text = _scalar(value).toLowerCase();
  return text == 'true' || text == '1';
}

String _scalar(Object? value) {
  if (value == null) {
    return '';
  }
  if (value is double) {
    if (value.isNaN || value.isInfinite) {
      return '';
    }
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

Map<String, dynamic> _masterMap(dynamic data) {
  if (data is! Map) {
    return const <String, dynamic>{};
  }
  final Map<String, dynamic> root = _asMap(data);
  final Map<String, dynamic> merged = Map<String, dynamic>.from(root);
  for (final String key in const <String>['data', 'model', 'result', 'body']) {
    final dynamic node = root[key];
    if (node is! Map) {
      continue;
    }
    _asMap(node).forEach((String childKey, dynamic value) {
      merged.putIfAbsent(childKey, () => value);
    });
  }
  return merged;
}

Map<String, dynamic>? _issueMap(dynamic data) {
  if (data is List) {
    Map<String, dynamic>? first;
    for (final dynamic item in data) {
      if (item is! Map) {
        continue;
      }
      final Map<String, dynamic> map = _asMap(item);
      first ??= map;
      if (_scalar(map['issue_id']).isNotEmpty) {
        return map;
      }
    }
    return first;
  }
  if (data is! Map) {
    return null;
  }
  final Map<String, dynamic> map = _asMap(data);
  final bool direct =
      map.containsKey('issue_id') ||
      map.containsKey('contract_id_fk') ||
      map.containsKey('title');
  if (direct && !_looksLikeCatalog(map)) {
    return map;
  }
  for (final String key in const <String>[
    'issue',
    'data',
    'model',
    'result',
    'body',
  ]) {
    final dynamic nested = map[key];
    if (nested == null) {
      continue;
    }
    final Map<String, dynamic>? found = _issueMap(nested);
    if (found != null) {
      return found;
    }
  }
  if (direct) {
    return map;
  }
  return null;
}

bool _looksLikeCatalog(Map<String, dynamic> map) {
  const Set<String> hints = <String>{
    'projectsList',
    'contractsList',
    'issuesStatusList',
    'issuesPriorityList',
    'issuesCategoryList',
    'issueTitlesList',
  };
  for (final String key in hints) {
    if (map.containsKey(key)) {
      return true;
    }
  }
  return false;
}

String? _findKey(Map<String, dynamic> map, List<String> keys) {
  for (final String key in keys) {
    if (map[key] is List) {
      return key;
    }
  }
  final Map<String, String> lower = <String, String>{
    for (final MapEntry<String, dynamic> entry in map.entries)
      entry.key.toLowerCase(): entry.key,
  };
  for (final String key in keys) {
    final String? actual = lower[key.toLowerCase()];
    if (actual != null && map[actual] is List) {
      return actual;
    }
  }
  return null;
}

List<IssueFormOption> _readList(
  dynamic data,
  IssueFormOption? Function(dynamic row) read,
) {
  if (data is! List) {
    return const <IssueFormOption>[];
  }
  final Map<String, IssueFormOption> unique = <String, IssueFormOption>{};
  for (final dynamic row in data) {
    final IssueFormOption? option = read(row);
    if (option == null) {
      continue;
    }
    unique.putIfAbsent(option.id, () => option);
  }
  return unique.values.toList(growable: false);
}

IssueFormOption? _genericOption(dynamic row) {
  if (row is! Map) {
    return _record(row, idKeys: const <String>[], labelKeys: const <String>[]);
  }
  final Map<String, dynamic> json = _asMap(row);
  final List<String> idKeys = <String>[];
  final List<String> labelKeys = <String>[];
  for (final String key in json.keys) {
    if (key == 'id' || key.endsWith('_fk') || key.endsWith('_id')) {
      idKeys.add(key);
    } else {
      labelKeys.add(key);
    }
  }
  return _record(row, idKeys: idKeys, labelKeys: labelKeys);
}

IssueFormOption? _record(
  dynamic row, {
  required List<String> idKeys,
  required List<String> labelKeys,
  bool joinLabels = false,
}) {
  if (row is Map) {
    final Map<String, dynamic> json = _asMap(row);
    String id = _pick(json, idKeys);
    String label = joinLabels ? _join(json, labelKeys) : _pick(json, labelKeys);
    if (id.isEmpty) {
      id = label;
    }
    if (label.isEmpty) {
      label = id;
    }
    if (id.isEmpty) {
      return null;
    }
    return IssueFormOption(
      id: id,
      label: label,
      projectId: _pick(json, const <String>['project_id_fk', 'project_id']),
      contractId: _pick(json, const <String>['contract_id_fk', 'contract_id']),
      categoryId: _pick(json, const <String>[
        'category_fk',
        'category_id',
        'category',
      ]),
      structureId: _pick(json, const <String>[
        'structure_fk',
        'structure_id',
        'structure',
      ]),
      departmentId: _pick(json, const <String>['department_fk']),
      contractTypeFk: _pick(json, const <String>['contract_type_fk']),
      issuesRelatedTo: _pick(json, const <String>['issues_related_to']),
    );
  }
  final String id = _scalar(row);
  if (id.isEmpty) {
    return null;
  }
  return IssueFormOption(id: id, label: id);
}

List<IssueFormOption> _pull(
  Map<String, List<IssueFormOption>> extras,
  List<String> hints,
) {
  String? found;
  for (final String key in extras.keys) {
    final String lower = key.toLowerCase();
    if (hints.any(lower.contains)) {
      found = key;
      break;
    }
  }
  if (found == null) {
    return const <IssueFormOption>[];
  }
  return extras.remove(found) ?? const <IssueFormOption>[];
}

String _join(Map<String, dynamic> json, List<String> keys) {
  final List<String> parts = <String>[];
  for (final String key in keys) {
    final String bit = _pick(json, <String>[key]);
    if (bit.isEmpty || parts.contains(bit)) {
      continue;
    }
    parts.add(bit);
  }
  return parts.join(' - ');
}

String _pick(Map<String, dynamic> json, List<String> keys) {
  for (final String key in keys) {
    final String text = _scalar(json[key]);
    if (text.isEmpty) {
      continue;
    }
    return text;
  }
  return '';
}

Map<String, dynamic> _asMap(dynamic data) {
  final Map<Object?, Object?> source = data as Map<Object?, Object?>;
  return Map<String, dynamic>.fromEntries(
    source.entries.map(
      (MapEntry<Object?, Object?> entry) =>
          MapEntry<String, dynamic>(entry.key.toString(), entry.value),
    ),
  );
}

/// Parses server replies from `/issue/add-issue`, `/issue/update-issue`, and
/// `/issue/verify-issue`, which may be boolean `true`, `"true"`, plain text,
/// or JSON `{ "success": "..." }` / `{ "error": "..." }`.
String parseIssueMutationMessage(dynamic raw, {required String fallback}) {
  if (raw == null) {
    return fallback;
  }
  dynamic decoded = raw;
  if (raw is String) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return fallback;
    }
    try {
      decoded = jsonDecode(trimmed);
    } on Object {
      decoded = trimmed;
    }
  }
  if (decoded is bool) {
    if (decoded) {
      return fallback;
    }
    throw StateError('Request failed.');
  }
  if (decoded is String) {
    final String text = decoded.trim();
    if (text.isEmpty || text.toLowerCase() == 'true') {
      return fallback;
    }
    if (text.toLowerCase() == 'false') {
      throw StateError('Request failed.');
    }
    return text;
  }
  if (decoded is Map) {
    final Map<String, dynamic> map = _asMap(decoded);
    final String error = _pick(map, const <String>['error', 'Error']);
    if (error.isNotEmpty) {
      throw StateError(error);
    }
    final dynamic success = map['success'] ?? map['Success'];
    if (success is bool) {
      if (success) {
        final String msg = _pick(map, const <String>[
          'message',
          'msg',
          'result',
        ]);
        return msg.isNotEmpty ? msg : fallback;
      }
      final String msg = _pick(map, const <String>['message', 'msg', 'result']);
      throw StateError(msg.isNotEmpty ? msg : 'Request failed.');
    }
    if (success != null) {
      final String s = _scalar(success);
      if (s.toLowerCase() == 'false') {
        final String msg = _pick(map, const <String>[
          'message',
          'msg',
          'result',
        ]);
        throw StateError(msg.isNotEmpty ? msg : 'Request failed.');
      }
      if (s.isNotEmpty && s.toLowerCase() != 'true') {
        return s;
      }
    }
    final String msg = _pick(map, const <String>['message', 'msg', 'result']);
    if (msg.isNotEmpty) {
      return msg;
    }
    return fallback;
  }
  return fallback;
}

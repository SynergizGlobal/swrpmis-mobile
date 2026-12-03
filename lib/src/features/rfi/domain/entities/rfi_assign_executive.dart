class RfiAssignProject {
  const RfiAssignProject({required this.projectId, required this.projectName});

  final String projectId;
  final String projectName;

  String get label => projectName.isEmpty ? projectId : projectName;

  factory RfiAssignProject.fromJson(Map<String, dynamic> json) {
    return RfiAssignProject(
      projectId: _text(json['projectId']),
      projectName: _text(json['projectName']),
    );
  }
}

class RfiAssignContract {
  const RfiAssignContract({
    required this.contractIdFk,
    required this.contractShortName,
    this.dyHodUserId = '',
  });

  final String contractIdFk;
  final String contractShortName;
  final String dyHodUserId;

  String get label =>
      contractShortName.isEmpty ? contractIdFk : contractShortName;

  factory RfiAssignContract.fromJson(Map<String, dynamic> json) {
    return RfiAssignContract(
      contractIdFk: _text(json['contractIdFk']),
      contractShortName: _text(json['contractShortName']),
      dyHodUserId: _text(json['dyHodUserId']),
    );
  }
}

class RfiAssignStructureOption {
  const RfiAssignStructureOption({
    required this.structureId,
    required this.structure,
    required this.contractId,
    required this.structureType,
  });

  final int structureId;
  final String structure;
  final String contractId;
  final String structureType;

  String get label => structure;

  String get chipLabel {
    final String name = structure.isEmpty ? structureId.toString() : structure;
    if (structureType.isEmpty) {
      return name;
    }
    return '$structureType - $name';
  }

  @override
  bool operator ==(Object other) {
    return other is RfiAssignStructureOption && other.structureId == structureId;
  }

  @override
  int get hashCode => structureId.hashCode;

  factory RfiAssignStructureOption.fromJson(Map<String, dynamic> json) {
    return RfiAssignStructureOption(
      structureId: _int(json['structureId']) ?? 0,
      structure: _text(json['structure']),
      contractId: _text(json['contractId']),
      structureType: _text(
        json['structureType'] ?? json['structureTypeFk'],
      ),
    );
  }
}

class RfiAssignExecutiveOption {
  const RfiAssignExecutiveOption({
    required this.userId,
    required this.userName,
    required this.department,
  });

  final String userId;
  final String userName;
  final String department;

  String get label {
    final String name = userName.isEmpty ? userId : userName;
    if (department.isEmpty) {
      return name;
    }
    return '$name ($department)';
  }

  @override
  bool operator ==(Object other) {
    return other is RfiAssignExecutiveOption && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;

  factory RfiAssignExecutiveOption.fromJson(Map<String, dynamic> json) {
    return RfiAssignExecutiveOption(
      userId: _text(json['userId']),
      userName: _text(json['userName'] ?? json['username']),
      department: _text(json['department']),
    );
  }
}

class RfiAssignExecutiveLog {
  const RfiAssignExecutiveLog({
    required this.id,
    required this.contract,
    required this.structureType,
    required this.structure,
    required this.assignedExecutive,
  });

  final int? id;
  final String contract;
  final String structureType;
  final String structure;
  final String assignedExecutive;

  factory RfiAssignExecutiveLog.fromJson(Map<String, dynamic> json) {
    return RfiAssignExecutiveLog(
      id: _int(json['id']),
      contract: _text(json['contract']),
      structureType: _text(json['structureType']),
      structure: _text(json['structure']),
      assignedExecutive: _text(json['assignedExecutive']),
    );
  }
}

List<RfiAssignProject> parseRfiAssignProjects(dynamic data) {
  return _dedupe(
    _maps(data, _isProject)
        .map(RfiAssignProject.fromJson)
        .where((RfiAssignProject item) => item.projectId.isNotEmpty)
        .toList(growable: false),
    (RfiAssignProject item) => item.projectId,
  );
}

List<RfiAssignContract> parseRfiAssignContracts(dynamic data) {
  return _dedupe(
    _maps(data, _isContract)
        .map(RfiAssignContract.fromJson)
        .where((RfiAssignContract item) => item.contractIdFk.isNotEmpty)
        .toList(growable: false),
    (RfiAssignContract item) => item.contractIdFk,
  );
}

List<RfiAssignExecutiveLog> parseRfiAssignExecutiveLogs(dynamic data) {
  return _maps(
    data,
    _isLog,
  ).map(RfiAssignExecutiveLog.fromJson).toList(growable: false);
}

List<String> parseRfiAssignStructureTypes(dynamic data) {
  final List<String> types = <String>[];
  void add(String value) {
    final String text = value.trim();
    if (text.isNotEmpty) {
      types.add(text);
    }
  }

  if (data is String) {
    add(data);
    return _dedupeStrings(types);
  }
  if (data is Map) {
    add(_text(data['structureType']));
    return _dedupeStrings(types);
  }
  if (data is List) {
    for (final Object? item in data) {
      if (item is String) {
        add(item);
      } else if (item is Map) {
        add(_text(item['structureType']));
      }
    }
    return _dedupeStrings(types);
  }
  for (final Map<String, dynamic> map in _maps(
    data,
    (Map<String, dynamic> row) =>
        row.containsKey('structureType') || row.length == 1,
  )) {
    add(_text(map['structureType']));
  }
  return _dedupeStrings(types);
}

List<RfiAssignStructureOption> parseRfiAssignStructures(dynamic data) {
  return _dedupe(
    _maps(data, _isStructure)
        .map(RfiAssignStructureOption.fromJson)
        .where(
          (RfiAssignStructureOption item) =>
              item.structureId > 0 && item.structure.isNotEmpty,
        )
        .toList(growable: false),
    (RfiAssignStructureOption item) => item.structureId.toString(),
  );
}

List<RfiAssignExecutiveOption> parseRfiAssignExecutives(dynamic data) {
  return _dedupe(
    _maps(data, _isExecutive)
        .map(RfiAssignExecutiveOption.fromJson)
        .where(
          (RfiAssignExecutiveOption item) => item.userId.isNotEmpty,
        )
        .toList(growable: false),
    (RfiAssignExecutiveOption item) => item.userId,
  );
}

Map<String, dynamic> buildRfiAssignExecutiveSubmitBody({
  required List<RfiAssignContract> contracts,
  required List<RfiAssignStructureOption> structures,
  required List<RfiAssignExecutiveOption> executives,
}) {
  return <String, dynamic>{
    'contract': contracts
        .map((RfiAssignContract item) => item.contractShortName)
        .toList(growable: false),
    'contractId': contracts
        .map((RfiAssignContract item) => item.contractIdFk)
        .toList(growable: false),
    'structureMappings': structures
        .map(
          (RfiAssignStructureOption item) => <String, String>{
            'contractId': item.contractId,
            'structureType': item.structureType,
            'structure': item.structure,
            'structureId': item.structureId.toString(),
          },
        )
        .toList(growable: false),
    'assignedPersonClient': executives
        .map((RfiAssignExecutiveOption item) => item.userName)
        .join(','),
    'department': executives
        .map((RfiAssignExecutiveOption item) => item.department)
        .join(','),
    'userId': executives
        .map((RfiAssignExecutiveOption item) => item.userId)
        .join(','),
  };
}

List<String> _dedupeStrings(List<String> items) {
  final Set<String> seen = <String>{};
  final List<String> result = <String>[];
  for (final String item in items) {
    if (seen.add(item)) {
      result.add(item);
    }
  }
  return result;
}

List<T> _dedupe<T>(List<T> items, String Function(T item) id) {
  final Set<String> seen = <String>{};
  final List<T> result = <T>[];
  for (final T item in items) {
    if (seen.add(id(item))) {
      result.add(item);
    }
  }
  return result;
}

List<Map<String, dynamic>> _maps(
  dynamic data,
  bool Function(Map<String, dynamic> map) isRow,
) {
  if (data is List) {
    return data
        .whereType<Map>()
        .map((Map item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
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
        return _maps(nested, isRow);
      }
      if (nested is Map) {
        final Map<String, dynamic> child = Map<String, dynamic>.from(nested);
        if (isRow(child)) {
          return <Map<String, dynamic>>[child];
        }
      }
    }
    if (isRow(map)) {
      return <Map<String, dynamic>>[map];
    }
  }
  return const <Map<String, dynamic>>[];
}

bool _isProject(Map<String, dynamic> map) {
  return map.containsKey('projectId') || map.containsKey('projectName');
}

bool _isContract(Map<String, dynamic> map) {
  return map.containsKey('contractIdFk') ||
      map.containsKey('contractShortName');
}

bool _isLog(Map<String, dynamic> map) {
  return map.containsKey('assignedExecutive') ||
      map.containsKey('structureType') ||
      map.containsKey('id');
}

bool _isStructure(Map<String, dynamic> map) {
  return map.containsKey('structureId') || map.containsKey('structure');
}

bool _isExecutive(Map<String, dynamic> map) {
  return map.containsKey('userId') || map.containsKey('userName');
}

String _text(Object? value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

int? _int(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    final String text = value.trim();
    if (text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }
    return int.tryParse(text);
  }
  return null;
}

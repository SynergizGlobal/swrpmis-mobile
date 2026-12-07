// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_database.dart';

// ignore_for_file: type=lint
class $SessionSnapshotsTable extends SessionSnapshots
    with TableInfo<$SessionSnapshotsTable, SessionSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userNameMeta = const VerificationMeta(
    'userName',
  );
  @override
  late final GeneratedColumn<String> userName = GeneratedColumn<String>(
    'user_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _departmentMeta = const VerificationMeta(
    'department',
  );
  @override
  late final GeneratedColumn<String> department = GeneratedColumn<String>(
    'department',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _designationMeta = const VerificationMeta(
    'designation',
  );
  @override
  late final GeneratedColumn<String> designation = GeneratedColumn<String>(
    'designation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _emailIdMeta = const VerificationMeta(
    'emailId',
  );
  @override
  late final GeneratedColumn<String> emailId = GeneratedColumn<String>(
    'email_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userTypeFkMeta = const VerificationMeta(
    'userTypeFk',
  );
  @override
  late final GeneratedColumn<String> userTypeFk = GeneratedColumn<String>(
    'user_type_fk',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _lastOnlineLoginMeta = const VerificationMeta(
    'lastOnlineLogin',
  );
  @override
  late final GeneratedColumn<DateTime> lastOnlineLogin =
      GeneratedColumn<DateTime>(
        'last_online_login',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _sessionJsonMeta = const VerificationMeta(
    'sessionJson',
  );
  @override
  late final GeneratedColumn<String> sessionJson = GeneratedColumn<String>(
    'session_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    userName,
    role,
    department,
    designation,
    emailId,
    userTypeFk,
    lastOnlineLogin,
    sessionJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_snapshot';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('user_name')) {
      context.handle(
        _userNameMeta,
        userName.isAcceptableOrUnknown(data['user_name']!, _userNameMeta),
      );
    } else if (isInserting) {
      context.missing(_userNameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('department')) {
      context.handle(
        _departmentMeta,
        department.isAcceptableOrUnknown(data['department']!, _departmentMeta),
      );
    } else if (isInserting) {
      context.missing(_departmentMeta);
    }
    if (data.containsKey('designation')) {
      context.handle(
        _designationMeta,
        designation.isAcceptableOrUnknown(
          data['designation']!,
          _designationMeta,
        ),
      );
    }
    if (data.containsKey('email_id')) {
      context.handle(
        _emailIdMeta,
        emailId.isAcceptableOrUnknown(data['email_id']!, _emailIdMeta),
      );
    }
    if (data.containsKey('user_type_fk')) {
      context.handle(
        _userTypeFkMeta,
        userTypeFk.isAcceptableOrUnknown(
          data['user_type_fk']!,
          _userTypeFkMeta,
        ),
      );
    }
    if (data.containsKey('last_online_login')) {
      context.handle(
        _lastOnlineLoginMeta,
        lastOnlineLogin.isAcceptableOrUnknown(
          data['last_online_login']!,
          _lastOnlineLoginMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastOnlineLoginMeta);
    }
    if (data.containsKey('session_json')) {
      context.handle(
        _sessionJsonMeta,
        sessionJson.isAcceptableOrUnknown(
          data['session_json']!,
          _sessionJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  SessionSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionSnapshot(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      userName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      department: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}department'],
      )!,
      designation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}designation'],
      )!,
      emailId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email_id'],
      )!,
      userTypeFk: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_type_fk'],
      )!,
      lastOnlineLogin: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_online_login'],
      )!,
      sessionJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_json'],
      )!,
    );
  }

  @override
  $SessionSnapshotsTable createAlias(String alias) {
    return $SessionSnapshotsTable(attachedDatabase, alias);
  }
}

class SessionSnapshot extends DataClass implements Insertable<SessionSnapshot> {
  final String userId;
  final String userName;
  final String role;
  final String department;
  final String designation;
  final String emailId;
  final String userTypeFk;
  final DateTime lastOnlineLogin;
  final String sessionJson;
  const SessionSnapshot({
    required this.userId,
    required this.userName,
    required this.role,
    required this.department,
    required this.designation,
    required this.emailId,
    required this.userTypeFk,
    required this.lastOnlineLogin,
    required this.sessionJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['user_name'] = Variable<String>(userName);
    map['role'] = Variable<String>(role);
    map['department'] = Variable<String>(department);
    map['designation'] = Variable<String>(designation);
    map['email_id'] = Variable<String>(emailId);
    map['user_type_fk'] = Variable<String>(userTypeFk);
    map['last_online_login'] = Variable<DateTime>(lastOnlineLogin);
    map['session_json'] = Variable<String>(sessionJson);
    return map;
  }

  SessionSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return SessionSnapshotsCompanion(
      userId: Value(userId),
      userName: Value(userName),
      role: Value(role),
      department: Value(department),
      designation: Value(designation),
      emailId: Value(emailId),
      userTypeFk: Value(userTypeFk),
      lastOnlineLogin: Value(lastOnlineLogin),
      sessionJson: Value(sessionJson),
    );
  }

  factory SessionSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionSnapshot(
      userId: serializer.fromJson<String>(json['userId']),
      userName: serializer.fromJson<String>(json['userName']),
      role: serializer.fromJson<String>(json['role']),
      department: serializer.fromJson<String>(json['department']),
      designation: serializer.fromJson<String>(json['designation']),
      emailId: serializer.fromJson<String>(json['emailId']),
      userTypeFk: serializer.fromJson<String>(json['userTypeFk']),
      lastOnlineLogin: serializer.fromJson<DateTime>(json['lastOnlineLogin']),
      sessionJson: serializer.fromJson<String>(json['sessionJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'userName': serializer.toJson<String>(userName),
      'role': serializer.toJson<String>(role),
      'department': serializer.toJson<String>(department),
      'designation': serializer.toJson<String>(designation),
      'emailId': serializer.toJson<String>(emailId),
      'userTypeFk': serializer.toJson<String>(userTypeFk),
      'lastOnlineLogin': serializer.toJson<DateTime>(lastOnlineLogin),
      'sessionJson': serializer.toJson<String>(sessionJson),
    };
  }

  SessionSnapshot copyWith({
    String? userId,
    String? userName,
    String? role,
    String? department,
    String? designation,
    String? emailId,
    String? userTypeFk,
    DateTime? lastOnlineLogin,
    String? sessionJson,
  }) => SessionSnapshot(
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    role: role ?? this.role,
    department: department ?? this.department,
    designation: designation ?? this.designation,
    emailId: emailId ?? this.emailId,
    userTypeFk: userTypeFk ?? this.userTypeFk,
    lastOnlineLogin: lastOnlineLogin ?? this.lastOnlineLogin,
    sessionJson: sessionJson ?? this.sessionJson,
  );
  SessionSnapshot copyWithCompanion(SessionSnapshotsCompanion data) {
    return SessionSnapshot(
      userId: data.userId.present ? data.userId.value : this.userId,
      userName: data.userName.present ? data.userName.value : this.userName,
      role: data.role.present ? data.role.value : this.role,
      department: data.department.present
          ? data.department.value
          : this.department,
      designation: data.designation.present
          ? data.designation.value
          : this.designation,
      emailId: data.emailId.present ? data.emailId.value : this.emailId,
      userTypeFk: data.userTypeFk.present
          ? data.userTypeFk.value
          : this.userTypeFk,
      lastOnlineLogin: data.lastOnlineLogin.present
          ? data.lastOnlineLogin.value
          : this.lastOnlineLogin,
      sessionJson: data.sessionJson.present
          ? data.sessionJson.value
          : this.sessionJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionSnapshot(')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('role: $role, ')
          ..write('department: $department, ')
          ..write('designation: $designation, ')
          ..write('emailId: $emailId, ')
          ..write('userTypeFk: $userTypeFk, ')
          ..write('lastOnlineLogin: $lastOnlineLogin, ')
          ..write('sessionJson: $sessionJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    userName,
    role,
    department,
    designation,
    emailId,
    userTypeFk,
    lastOnlineLogin,
    sessionJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionSnapshot &&
          other.userId == this.userId &&
          other.userName == this.userName &&
          other.role == this.role &&
          other.department == this.department &&
          other.designation == this.designation &&
          other.emailId == this.emailId &&
          other.userTypeFk == this.userTypeFk &&
          other.lastOnlineLogin == this.lastOnlineLogin &&
          other.sessionJson == this.sessionJson);
}

class SessionSnapshotsCompanion extends UpdateCompanion<SessionSnapshot> {
  final Value<String> userId;
  final Value<String> userName;
  final Value<String> role;
  final Value<String> department;
  final Value<String> designation;
  final Value<String> emailId;
  final Value<String> userTypeFk;
  final Value<DateTime> lastOnlineLogin;
  final Value<String> sessionJson;
  final Value<int> rowid;
  const SessionSnapshotsCompanion({
    this.userId = const Value.absent(),
    this.userName = const Value.absent(),
    this.role = const Value.absent(),
    this.department = const Value.absent(),
    this.designation = const Value.absent(),
    this.emailId = const Value.absent(),
    this.userTypeFk = const Value.absent(),
    this.lastOnlineLogin = const Value.absent(),
    this.sessionJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionSnapshotsCompanion.insert({
    required String userId,
    required String userName,
    required String role,
    required String department,
    this.designation = const Value.absent(),
    this.emailId = const Value.absent(),
    this.userTypeFk = const Value.absent(),
    required DateTime lastOnlineLogin,
    required String sessionJson,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       userName = Value(userName),
       role = Value(role),
       department = Value(department),
       lastOnlineLogin = Value(lastOnlineLogin),
       sessionJson = Value(sessionJson);
  static Insertable<SessionSnapshot> custom({
    Expression<String>? userId,
    Expression<String>? userName,
    Expression<String>? role,
    Expression<String>? department,
    Expression<String>? designation,
    Expression<String>? emailId,
    Expression<String>? userTypeFk,
    Expression<DateTime>? lastOnlineLogin,
    Expression<String>? sessionJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (userName != null) 'user_name': userName,
      if (role != null) 'role': role,
      if (department != null) 'department': department,
      if (designation != null) 'designation': designation,
      if (emailId != null) 'email_id': emailId,
      if (userTypeFk != null) 'user_type_fk': userTypeFk,
      if (lastOnlineLogin != null) 'last_online_login': lastOnlineLogin,
      if (sessionJson != null) 'session_json': sessionJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionSnapshotsCompanion copyWith({
    Value<String>? userId,
    Value<String>? userName,
    Value<String>? role,
    Value<String>? department,
    Value<String>? designation,
    Value<String>? emailId,
    Value<String>? userTypeFk,
    Value<DateTime>? lastOnlineLogin,
    Value<String>? sessionJson,
    Value<int>? rowid,
  }) {
    return SessionSnapshotsCompanion(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      role: role ?? this.role,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      emailId: emailId ?? this.emailId,
      userTypeFk: userTypeFk ?? this.userTypeFk,
      lastOnlineLogin: lastOnlineLogin ?? this.lastOnlineLogin,
      sessionJson: sessionJson ?? this.sessionJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (userName.present) {
      map['user_name'] = Variable<String>(userName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (department.present) {
      map['department'] = Variable<String>(department.value);
    }
    if (designation.present) {
      map['designation'] = Variable<String>(designation.value);
    }
    if (emailId.present) {
      map['email_id'] = Variable<String>(emailId.value);
    }
    if (userTypeFk.present) {
      map['user_type_fk'] = Variable<String>(userTypeFk.value);
    }
    if (lastOnlineLogin.present) {
      map['last_online_login'] = Variable<DateTime>(lastOnlineLogin.value);
    }
    if (sessionJson.present) {
      map['session_json'] = Variable<String>(sessionJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionSnapshotsCompanion(')
          ..write('userId: $userId, ')
          ..write('userName: $userName, ')
          ..write('role: $role, ')
          ..write('department: $department, ')
          ..write('designation: $designation, ')
          ..write('emailId: $emailId, ')
          ..write('userTypeFk: $userTypeFk, ')
          ..write('lastOnlineLogin: $lastOnlineLogin, ')
          ..write('sessionJson: $sessionJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetasTable extends SyncMetas
    with TableInfo<$SyncMetasTable, SyncMeta> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moduleMeta = const VerificationMeta('module');
  @override
  late final GeneratedColumn<String> module = GeneratedColumn<String>(
    'module',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSuccessAtMeta = const VerificationMeta(
    'lastSuccessAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSuccessAt =
      GeneratedColumn<DateTime>(
        'last_success_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    module,
    lastSuccessAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncMeta> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('module')) {
      context.handle(
        _moduleMeta,
        module.isAcceptableOrUnknown(data['module']!, _moduleMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleMeta);
    }
    if (data.containsKey('last_success_at')) {
      context.handle(
        _lastSuccessAtMeta,
        lastSuccessAt.isAcceptableOrUnknown(
          data['last_success_at']!,
          _lastSuccessAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, module};
  @override
  SyncMeta map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMeta(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      module: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module'],
      )!,
      lastSuccessAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_success_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $SyncMetasTable createAlias(String alias) {
    return $SyncMetasTable(attachedDatabase, alias);
  }
}

class SyncMeta extends DataClass implements Insertable<SyncMeta> {
  final String userId;
  final String module;
  final DateTime? lastSuccessAt;
  final String? lastError;
  const SyncMeta({
    required this.userId,
    required this.module,
    this.lastSuccessAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['module'] = Variable<String>(module);
    if (!nullToAbsent || lastSuccessAt != null) {
      map['last_success_at'] = Variable<DateTime>(lastSuccessAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  SyncMetasCompanion toCompanion(bool nullToAbsent) {
    return SyncMetasCompanion(
      userId: Value(userId),
      module: Value(module),
      lastSuccessAt: lastSuccessAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSuccessAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory SyncMeta.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMeta(
      userId: serializer.fromJson<String>(json['userId']),
      module: serializer.fromJson<String>(json['module']),
      lastSuccessAt: serializer.fromJson<DateTime?>(json['lastSuccessAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'module': serializer.toJson<String>(module),
      'lastSuccessAt': serializer.toJson<DateTime?>(lastSuccessAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  SyncMeta copyWith({
    String? userId,
    String? module,
    Value<DateTime?> lastSuccessAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => SyncMeta(
    userId: userId ?? this.userId,
    module: module ?? this.module,
    lastSuccessAt: lastSuccessAt.present
        ? lastSuccessAt.value
        : this.lastSuccessAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  SyncMeta copyWithCompanion(SyncMetasCompanion data) {
    return SyncMeta(
      userId: data.userId.present ? data.userId.value : this.userId,
      module: data.module.present ? data.module.value : this.module,
      lastSuccessAt: data.lastSuccessAt.present
          ? data.lastSuccessAt.value
          : this.lastSuccessAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMeta(')
          ..write('userId: $userId, ')
          ..write('module: $module, ')
          ..write('lastSuccessAt: $lastSuccessAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, module, lastSuccessAt, lastError);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMeta &&
          other.userId == this.userId &&
          other.module == this.module &&
          other.lastSuccessAt == this.lastSuccessAt &&
          other.lastError == this.lastError);
}

class SyncMetasCompanion extends UpdateCompanion<SyncMeta> {
  final Value<String> userId;
  final Value<String> module;
  final Value<DateTime?> lastSuccessAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const SyncMetasCompanion({
    this.userId = const Value.absent(),
    this.module = const Value.absent(),
    this.lastSuccessAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetasCompanion.insert({
    required String userId,
    required String module,
    this.lastSuccessAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       module = Value(module);
  static Insertable<SyncMeta> custom({
    Expression<String>? userId,
    Expression<String>? module,
    Expression<DateTime>? lastSuccessAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (module != null) 'module': module,
      if (lastSuccessAt != null) 'last_success_at': lastSuccessAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetasCompanion copyWith({
    Value<String>? userId,
    Value<String>? module,
    Value<DateTime?>? lastSuccessAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return SyncMetasCompanion(
      userId: userId ?? this.userId,
      module: module ?? this.module,
      lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (module.present) {
      map['module'] = Variable<String>(module.value);
    }
    if (lastSuccessAt.present) {
      map['last_success_at'] = Variable<DateTime>(lastSuccessAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetasCompanion(')
          ..write('userId: $userId, ')
          ..write('module: $module, ')
          ..write('lastSuccessAt: $lastSuccessAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedRecordsTable extends CachedRecords
    with TableInfo<$CachedRecordsTable, CachedRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _moduleMeta = const VerificationMeta('module');
  @override
  late final GeneratedColumn<String> module = GeneratedColumn<String>(
    'module',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    module,
    serverId,
    userId,
    json,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_record';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('module')) {
      context.handle(
        _moduleMeta,
        module.isAcceptableOrUnknown(data['module']!, _moduleMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      module: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedRecordsTable createAlias(String alias) {
    return $CachedRecordsTable(attachedDatabase, alias);
  }
}

class CachedRecord extends DataClass implements Insertable<CachedRecord> {
  final int id;
  final String module;
  final String serverId;
  final String userId;
  final String json;
  final DateTime updatedAt;
  const CachedRecord({
    required this.id,
    required this.module,
    required this.serverId,
    required this.userId,
    required this.json,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['module'] = Variable<String>(module);
    map['server_id'] = Variable<String>(serverId);
    map['user_id'] = Variable<String>(userId);
    map['json'] = Variable<String>(json);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedRecordsCompanion toCompanion(bool nullToAbsent) {
    return CachedRecordsCompanion(
      id: Value(id),
      module: Value(module),
      serverId: Value(serverId),
      userId: Value(userId),
      json: Value(json),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedRecord(
      id: serializer.fromJson<int>(json['id']),
      module: serializer.fromJson<String>(json['module']),
      serverId: serializer.fromJson<String>(json['serverId']),
      userId: serializer.fromJson<String>(json['userId']),
      json: serializer.fromJson<String>(json['json']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'module': serializer.toJson<String>(module),
      'serverId': serializer.toJson<String>(serverId),
      'userId': serializer.toJson<String>(userId),
      'json': serializer.toJson<String>(json),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedRecord copyWith({
    int? id,
    String? module,
    String? serverId,
    String? userId,
    String? json,
    DateTime? updatedAt,
  }) => CachedRecord(
    id: id ?? this.id,
    module: module ?? this.module,
    serverId: serverId ?? this.serverId,
    userId: userId ?? this.userId,
    json: json ?? this.json,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedRecord copyWithCompanion(CachedRecordsCompanion data) {
    return CachedRecord(
      id: data.id.present ? data.id.value : this.id,
      module: data.module.present ? data.module.value : this.module,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      userId: data.userId.present ? data.userId.value : this.userId,
      json: data.json.present ? data.json.value : this.json,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecord(')
          ..write('id: $id, ')
          ..write('module: $module, ')
          ..write('serverId: $serverId, ')
          ..write('userId: $userId, ')
          ..write('json: $json, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, module, serverId, userId, json, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedRecord &&
          other.id == this.id &&
          other.module == this.module &&
          other.serverId == this.serverId &&
          other.userId == this.userId &&
          other.json == this.json &&
          other.updatedAt == this.updatedAt);
}

class CachedRecordsCompanion extends UpdateCompanion<CachedRecord> {
  final Value<int> id;
  final Value<String> module;
  final Value<String> serverId;
  final Value<String> userId;
  final Value<String> json;
  final Value<DateTime> updatedAt;
  const CachedRecordsCompanion({
    this.id = const Value.absent(),
    this.module = const Value.absent(),
    this.serverId = const Value.absent(),
    this.userId = const Value.absent(),
    this.json = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  CachedRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String module,
    required String serverId,
    required String userId,
    required String json,
    required DateTime updatedAt,
  }) : module = Value(module),
       serverId = Value(serverId),
       userId = Value(userId),
       json = Value(json),
       updatedAt = Value(updatedAt);
  static Insertable<CachedRecord> custom({
    Expression<int>? id,
    Expression<String>? module,
    Expression<String>? serverId,
    Expression<String>? userId,
    Expression<String>? json,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (module != null) 'module': module,
      if (serverId != null) 'server_id': serverId,
      if (userId != null) 'user_id': userId,
      if (json != null) 'json': json,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  CachedRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? module,
    Value<String>? serverId,
    Value<String>? userId,
    Value<String>? json,
    Value<DateTime>? updatedAt,
  }) {
    return CachedRecordsCompanion(
      id: id ?? this.id,
      module: module ?? this.module,
      serverId: serverId ?? this.serverId,
      userId: userId ?? this.userId,
      json: json ?? this.json,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (module.present) {
      map['module'] = Variable<String>(module.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedRecordsCompanion(')
          ..write('id: $id, ')
          ..write('module: $module, ')
          ..write('serverId: $serverId, ')
          ..write('userId: $userId, ')
          ..write('json: $json, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DraftsTable extends Drafts with TableInfo<$DraftsTable, Draft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moduleMeta = const VerificationMeta('module');
  @override
  late final GeneratedColumn<String> module = GeneratedColumn<String>(
    'module',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverRfiIdMeta = const VerificationMeta(
    'serverRfiId',
  );
  @override
  late final GeneratedColumn<String> serverRfiId = GeneratedColumn<String>(
    'server_rfi_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedStatusMeta = const VerificationMeta(
    'expectedStatus',
  );
  @override
  late final GeneratedColumn<String> expectedStatus = GeneratedColumn<String>(
    'expected_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverMessageMeta = const VerificationMeta(
    'serverMessage',
  );
  @override
  late final GeneratedColumn<String> serverMessage = GeneratedColumn<String>(
    'server_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientUuid,
    userId,
    module,
    serverRfiId,
    expectedStatus,
    payloadJson,
    state,
    serverMessage,
    updatedAt,
    syncedAt,
    serverId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft';
  @override
  VerificationContext validateIntegrity(
    Insertable<Draft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('module')) {
      context.handle(
        _moduleMeta,
        module.isAcceptableOrUnknown(data['module']!, _moduleMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleMeta);
    }
    if (data.containsKey('server_rfi_id')) {
      context.handle(
        _serverRfiIdMeta,
        serverRfiId.isAcceptableOrUnknown(
          data['server_rfi_id']!,
          _serverRfiIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverRfiIdMeta);
    }
    if (data.containsKey('expected_status')) {
      context.handle(
        _expectedStatusMeta,
        expectedStatus.isAcceptableOrUnknown(
          data['expected_status']!,
          _expectedStatusMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('server_message')) {
      context.handle(
        _serverMessageMeta,
        serverMessage.isAcceptableOrUnknown(
          data['server_message']!,
          _serverMessageMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientUuid};
  @override
  Draft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Draft(
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      module: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module'],
      )!,
      serverRfiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_rfi_id'],
      )!,
      expectedStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expected_status'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      serverMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_message'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
    );
  }

  @override
  $DraftsTable createAlias(String alias) {
    return $DraftsTable(attachedDatabase, alias);
  }
}

class Draft extends DataClass implements Insertable<Draft> {
  final String clientUuid;
  final String userId;
  final String module;
  final String serverRfiId;
  final String? expectedStatus;
  final String payloadJson;
  final String state;
  final String? serverMessage;
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final String? serverId;
  const Draft({
    required this.clientUuid,
    required this.userId,
    required this.module,
    required this.serverRfiId,
    this.expectedStatus,
    required this.payloadJson,
    required this.state,
    this.serverMessage,
    required this.updatedAt,
    this.syncedAt,
    this.serverId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_uuid'] = Variable<String>(clientUuid);
    map['user_id'] = Variable<String>(userId);
    map['module'] = Variable<String>(module);
    map['server_rfi_id'] = Variable<String>(serverRfiId);
    if (!nullToAbsent || expectedStatus != null) {
      map['expected_status'] = Variable<String>(expectedStatus);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || serverMessage != null) {
      map['server_message'] = Variable<String>(serverMessage);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(
      clientUuid: Value(clientUuid),
      userId: Value(userId),
      module: Value(module),
      serverRfiId: Value(serverRfiId),
      expectedStatus: expectedStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(expectedStatus),
      payloadJson: Value(payloadJson),
      state: Value(state),
      serverMessage: serverMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(serverMessage),
      updatedAt: Value(updatedAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
    );
  }

  factory Draft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Draft(
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      userId: serializer.fromJson<String>(json['userId']),
      module: serializer.fromJson<String>(json['module']),
      serverRfiId: serializer.fromJson<String>(json['serverRfiId']),
      expectedStatus: serializer.fromJson<String?>(json['expectedStatus']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      state: serializer.fromJson<String>(json['state']),
      serverMessage: serializer.fromJson<String?>(json['serverMessage']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      serverId: serializer.fromJson<String?>(json['serverId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientUuid': serializer.toJson<String>(clientUuid),
      'userId': serializer.toJson<String>(userId),
      'module': serializer.toJson<String>(module),
      'serverRfiId': serializer.toJson<String>(serverRfiId),
      'expectedStatus': serializer.toJson<String?>(expectedStatus),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'state': serializer.toJson<String>(state),
      'serverMessage': serializer.toJson<String?>(serverMessage),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'serverId': serializer.toJson<String?>(serverId),
    };
  }

  Draft copyWith({
    String? clientUuid,
    String? userId,
    String? module,
    String? serverRfiId,
    Value<String?> expectedStatus = const Value.absent(),
    String? payloadJson,
    String? state,
    Value<String?> serverMessage = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
    Value<String?> serverId = const Value.absent(),
  }) => Draft(
    clientUuid: clientUuid ?? this.clientUuid,
    userId: userId ?? this.userId,
    module: module ?? this.module,
    serverRfiId: serverRfiId ?? this.serverRfiId,
    expectedStatus: expectedStatus.present
        ? expectedStatus.value
        : this.expectedStatus,
    payloadJson: payloadJson ?? this.payloadJson,
    state: state ?? this.state,
    serverMessage: serverMessage.present
        ? serverMessage.value
        : this.serverMessage,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    serverId: serverId.present ? serverId.value : this.serverId,
  );
  Draft copyWithCompanion(DraftsCompanion data) {
    return Draft(
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      userId: data.userId.present ? data.userId.value : this.userId,
      module: data.module.present ? data.module.value : this.module,
      serverRfiId: data.serverRfiId.present
          ? data.serverRfiId.value
          : this.serverRfiId,
      expectedStatus: data.expectedStatus.present
          ? data.expectedStatus.value
          : this.expectedStatus,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      state: data.state.present ? data.state.value : this.state,
      serverMessage: data.serverMessage.present
          ? data.serverMessage.value
          : this.serverMessage,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Draft(')
          ..write('clientUuid: $clientUuid, ')
          ..write('userId: $userId, ')
          ..write('module: $module, ')
          ..write('serverRfiId: $serverRfiId, ')
          ..write('expectedStatus: $expectedStatus, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('state: $state, ')
          ..write('serverMessage: $serverMessage, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('serverId: $serverId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientUuid,
    userId,
    module,
    serverRfiId,
    expectedStatus,
    payloadJson,
    state,
    serverMessage,
    updatedAt,
    syncedAt,
    serverId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Draft &&
          other.clientUuid == this.clientUuid &&
          other.userId == this.userId &&
          other.module == this.module &&
          other.serverRfiId == this.serverRfiId &&
          other.expectedStatus == this.expectedStatus &&
          other.payloadJson == this.payloadJson &&
          other.state == this.state &&
          other.serverMessage == this.serverMessage &&
          other.updatedAt == this.updatedAt &&
          other.syncedAt == this.syncedAt &&
          other.serverId == this.serverId);
}

class DraftsCompanion extends UpdateCompanion<Draft> {
  final Value<String> clientUuid;
  final Value<String> userId;
  final Value<String> module;
  final Value<String> serverRfiId;
  final Value<String?> expectedStatus;
  final Value<String> payloadJson;
  final Value<String> state;
  final Value<String?> serverMessage;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> syncedAt;
  final Value<String?> serverId;
  final Value<int> rowid;
  const DraftsCompanion({
    this.clientUuid = const Value.absent(),
    this.userId = const Value.absent(),
    this.module = const Value.absent(),
    this.serverRfiId = const Value.absent(),
    this.expectedStatus = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.state = const Value.absent(),
    this.serverMessage = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.serverId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsCompanion.insert({
    required String clientUuid,
    required String userId,
    required String module,
    required String serverRfiId,
    this.expectedStatus = const Value.absent(),
    required String payloadJson,
    required String state,
    this.serverMessage = const Value.absent(),
    required DateTime updatedAt,
    this.syncedAt = const Value.absent(),
    this.serverId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       userId = Value(userId),
       module = Value(module),
       serverRfiId = Value(serverRfiId),
       payloadJson = Value(payloadJson),
       state = Value(state),
       updatedAt = Value(updatedAt);
  static Insertable<Draft> custom({
    Expression<String>? clientUuid,
    Expression<String>? userId,
    Expression<String>? module,
    Expression<String>? serverRfiId,
    Expression<String>? expectedStatus,
    Expression<String>? payloadJson,
    Expression<String>? state,
    Expression<String>? serverMessage,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? syncedAt,
    Expression<String>? serverId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (userId != null) 'user_id': userId,
      if (module != null) 'module': module,
      if (serverRfiId != null) 'server_rfi_id': serverRfiId,
      if (expectedStatus != null) 'expected_status': expectedStatus,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (state != null) 'state': state,
      if (serverMessage != null) 'server_message': serverMessage,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (serverId != null) 'server_id': serverId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsCompanion copyWith({
    Value<String>? clientUuid,
    Value<String>? userId,
    Value<String>? module,
    Value<String>? serverRfiId,
    Value<String?>? expectedStatus,
    Value<String>? payloadJson,
    Value<String>? state,
    Value<String?>? serverMessage,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? syncedAt,
    Value<String?>? serverId,
    Value<int>? rowid,
  }) {
    return DraftsCompanion(
      clientUuid: clientUuid ?? this.clientUuid,
      userId: userId ?? this.userId,
      module: module ?? this.module,
      serverRfiId: serverRfiId ?? this.serverRfiId,
      expectedStatus: expectedStatus ?? this.expectedStatus,
      payloadJson: payloadJson ?? this.payloadJson,
      state: state ?? this.state,
      serverMessage: serverMessage ?? this.serverMessage,
      updatedAt: updatedAt ?? this.updatedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      serverId: serverId ?? this.serverId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (module.present) {
      map['module'] = Variable<String>(module.value);
    }
    if (serverRfiId.present) {
      map['server_rfi_id'] = Variable<String>(serverRfiId.value);
    }
    if (expectedStatus.present) {
      map['expected_status'] = Variable<String>(expectedStatus.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (serverMessage.present) {
      map['server_message'] = Variable<String>(serverMessage.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('clientUuid: $clientUuid, ')
          ..write('userId: $userId, ')
          ..write('module: $module, ')
          ..write('serverRfiId: $serverRfiId, ')
          ..write('expectedStatus: $expectedStatus, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('state: $state, ')
          ..write('serverMessage: $serverMessage, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('serverId: $serverId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DraftFilesTable extends DraftFiles
    with TableInfo<$DraftFilesTable, DraftFile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _draftIdMeta = const VerificationMeta(
    'draftId',
  );
  @override
  late final GeneratedColumn<String> draftId = GeneratedColumn<String>(
    'draft_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadStateMeta = const VerificationMeta(
    'uploadState',
  );
  @override
  late final GeneratedColumn<String> uploadState = GeneratedColumn<String>(
    'upload_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    draftId,
    localPath,
    fileName,
    kind,
    uploadState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draft_file';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftFile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('draft_id')) {
      context.handle(
        _draftIdMeta,
        draftId.isAcceptableOrUnknown(data['draft_id']!, _draftIdMeta),
      );
    } else if (isInserting) {
      context.missing(_draftIdMeta);
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    } else if (isInserting) {
      context.missing(_localPathMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('upload_state')) {
      context.handle(
        _uploadStateMeta,
        uploadState.isAcceptableOrUnknown(
          data['upload_state']!,
          _uploadStateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_uploadStateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DraftFile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftFile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      draftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft_id'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      uploadState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upload_state'],
      )!,
    );
  }

  @override
  $DraftFilesTable createAlias(String alias) {
    return $DraftFilesTable(attachedDatabase, alias);
  }
}

class DraftFile extends DataClass implements Insertable<DraftFile> {
  final int id;
  final String draftId;
  final String localPath;
  final String fileName;
  final String kind;
  final String uploadState;
  const DraftFile({
    required this.id,
    required this.draftId,
    required this.localPath,
    required this.fileName,
    required this.kind,
    required this.uploadState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['draft_id'] = Variable<String>(draftId);
    map['local_path'] = Variable<String>(localPath);
    map['file_name'] = Variable<String>(fileName);
    map['kind'] = Variable<String>(kind);
    map['upload_state'] = Variable<String>(uploadState);
    return map;
  }

  DraftFilesCompanion toCompanion(bool nullToAbsent) {
    return DraftFilesCompanion(
      id: Value(id),
      draftId: Value(draftId),
      localPath: Value(localPath),
      fileName: Value(fileName),
      kind: Value(kind),
      uploadState: Value(uploadState),
    );
  }

  factory DraftFile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftFile(
      id: serializer.fromJson<int>(json['id']),
      draftId: serializer.fromJson<String>(json['draftId']),
      localPath: serializer.fromJson<String>(json['localPath']),
      fileName: serializer.fromJson<String>(json['fileName']),
      kind: serializer.fromJson<String>(json['kind']),
      uploadState: serializer.fromJson<String>(json['uploadState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'draftId': serializer.toJson<String>(draftId),
      'localPath': serializer.toJson<String>(localPath),
      'fileName': serializer.toJson<String>(fileName),
      'kind': serializer.toJson<String>(kind),
      'uploadState': serializer.toJson<String>(uploadState),
    };
  }

  DraftFile copyWith({
    int? id,
    String? draftId,
    String? localPath,
    String? fileName,
    String? kind,
    String? uploadState,
  }) => DraftFile(
    id: id ?? this.id,
    draftId: draftId ?? this.draftId,
    localPath: localPath ?? this.localPath,
    fileName: fileName ?? this.fileName,
    kind: kind ?? this.kind,
    uploadState: uploadState ?? this.uploadState,
  );
  DraftFile copyWithCompanion(DraftFilesCompanion data) {
    return DraftFile(
      id: data.id.present ? data.id.value : this.id,
      draftId: data.draftId.present ? data.draftId.value : this.draftId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      kind: data.kind.present ? data.kind.value : this.kind,
      uploadState: data.uploadState.present
          ? data.uploadState.value
          : this.uploadState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftFile(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('localPath: $localPath, ')
          ..write('fileName: $fileName, ')
          ..write('kind: $kind, ')
          ..write('uploadState: $uploadState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, draftId, localPath, fileName, kind, uploadState);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftFile &&
          other.id == this.id &&
          other.draftId == this.draftId &&
          other.localPath == this.localPath &&
          other.fileName == this.fileName &&
          other.kind == this.kind &&
          other.uploadState == this.uploadState);
}

class DraftFilesCompanion extends UpdateCompanion<DraftFile> {
  final Value<int> id;
  final Value<String> draftId;
  final Value<String> localPath;
  final Value<String> fileName;
  final Value<String> kind;
  final Value<String> uploadState;
  const DraftFilesCompanion({
    this.id = const Value.absent(),
    this.draftId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.fileName = const Value.absent(),
    this.kind = const Value.absent(),
    this.uploadState = const Value.absent(),
  });
  DraftFilesCompanion.insert({
    this.id = const Value.absent(),
    required String draftId,
    required String localPath,
    required String fileName,
    required String kind,
    required String uploadState,
  }) : draftId = Value(draftId),
       localPath = Value(localPath),
       fileName = Value(fileName),
       kind = Value(kind),
       uploadState = Value(uploadState);
  static Insertable<DraftFile> custom({
    Expression<int>? id,
    Expression<String>? draftId,
    Expression<String>? localPath,
    Expression<String>? fileName,
    Expression<String>? kind,
    Expression<String>? uploadState,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (draftId != null) 'draft_id': draftId,
      if (localPath != null) 'local_path': localPath,
      if (fileName != null) 'file_name': fileName,
      if (kind != null) 'kind': kind,
      if (uploadState != null) 'upload_state': uploadState,
    });
  }

  DraftFilesCompanion copyWith({
    Value<int>? id,
    Value<String>? draftId,
    Value<String>? localPath,
    Value<String>? fileName,
    Value<String>? kind,
    Value<String>? uploadState,
  }) {
    return DraftFilesCompanion(
      id: id ?? this.id,
      draftId: draftId ?? this.draftId,
      localPath: localPath ?? this.localPath,
      fileName: fileName ?? this.fileName,
      kind: kind ?? this.kind,
      uploadState: uploadState ?? this.uploadState,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (draftId.present) {
      map['draft_id'] = Variable<String>(draftId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (uploadState.present) {
      map['upload_state'] = Variable<String>(uploadState.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftFilesCompanion(')
          ..write('id: $id, ')
          ..write('draftId: $draftId, ')
          ..write('localPath: $localPath, ')
          ..write('fileName: $fileName, ')
          ..write('kind: $kind, ')
          ..write('uploadState: $uploadState')
          ..write(')'))
        .toString();
  }
}

abstract class _$OfflineDatabase extends GeneratedDatabase {
  _$OfflineDatabase(QueryExecutor e) : super(e);
  $OfflineDatabaseManager get managers => $OfflineDatabaseManager(this);
  late final $SessionSnapshotsTable sessionSnapshots = $SessionSnapshotsTable(
    this,
  );
  late final $SyncMetasTable syncMetas = $SyncMetasTable(this);
  late final $CachedRecordsTable cachedRecords = $CachedRecordsTable(this);
  late final $DraftsTable drafts = $DraftsTable(this);
  late final $DraftFilesTable draftFiles = $DraftFilesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    sessionSnapshots,
    syncMetas,
    cachedRecords,
    drafts,
    draftFiles,
  ];
}

typedef $$SessionSnapshotsTableCreateCompanionBuilder =
    SessionSnapshotsCompanion Function({
      required String userId,
      required String userName,
      required String role,
      required String department,
      Value<String> designation,
      Value<String> emailId,
      Value<String> userTypeFk,
      required DateTime lastOnlineLogin,
      required String sessionJson,
      Value<int> rowid,
    });
typedef $$SessionSnapshotsTableUpdateCompanionBuilder =
    SessionSnapshotsCompanion Function({
      Value<String> userId,
      Value<String> userName,
      Value<String> role,
      Value<String> department,
      Value<String> designation,
      Value<String> emailId,
      Value<String> userTypeFk,
      Value<DateTime> lastOnlineLogin,
      Value<String> sessionJson,
      Value<int> rowid,
    });

class $$SessionSnapshotsTableFilterComposer
    extends Composer<_$OfflineDatabase, $SessionSnapshotsTable> {
  $$SessionSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get designation => $composableBuilder(
    column: $table.designation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emailId => $composableBuilder(
    column: $table.emailId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userTypeFk => $composableBuilder(
    column: $table.userTypeFk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastOnlineLogin => $composableBuilder(
    column: $table.lastOnlineLogin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionJson => $composableBuilder(
    column: $table.sessionJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionSnapshotsTableOrderingComposer
    extends Composer<_$OfflineDatabase, $SessionSnapshotsTable> {
  $$SessionSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userName => $composableBuilder(
    column: $table.userName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get designation => $composableBuilder(
    column: $table.designation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emailId => $composableBuilder(
    column: $table.emailId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userTypeFk => $composableBuilder(
    column: $table.userTypeFk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastOnlineLogin => $composableBuilder(
    column: $table.lastOnlineLogin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionJson => $composableBuilder(
    column: $table.sessionJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionSnapshotsTableAnnotationComposer
    extends Composer<_$OfflineDatabase, $SessionSnapshotsTable> {
  $$SessionSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get userName =>
      $composableBuilder(column: $table.userName, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get department => $composableBuilder(
    column: $table.department,
    builder: (column) => column,
  );

  GeneratedColumn<String> get designation => $composableBuilder(
    column: $table.designation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get emailId =>
      $composableBuilder(column: $table.emailId, builder: (column) => column);

  GeneratedColumn<String> get userTypeFk => $composableBuilder(
    column: $table.userTypeFk,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastOnlineLogin => $composableBuilder(
    column: $table.lastOnlineLogin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessionJson => $composableBuilder(
    column: $table.sessionJson,
    builder: (column) => column,
  );
}

class $$SessionSnapshotsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $SessionSnapshotsTable,
          SessionSnapshot,
          $$SessionSnapshotsTableFilterComposer,
          $$SessionSnapshotsTableOrderingComposer,
          $$SessionSnapshotsTableAnnotationComposer,
          $$SessionSnapshotsTableCreateCompanionBuilder,
          $$SessionSnapshotsTableUpdateCompanionBuilder,
          (
            SessionSnapshot,
            BaseReferences<
              _$OfflineDatabase,
              $SessionSnapshotsTable,
              SessionSnapshot
            >,
          ),
          SessionSnapshot,
          PrefetchHooks Function()
        > {
  $$SessionSnapshotsTableTableManager(
    _$OfflineDatabase db,
    $SessionSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> userName = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> department = const Value.absent(),
                Value<String> designation = const Value.absent(),
                Value<String> emailId = const Value.absent(),
                Value<String> userTypeFk = const Value.absent(),
                Value<DateTime> lastOnlineLogin = const Value.absent(),
                Value<String> sessionJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionSnapshotsCompanion(
                userId: userId,
                userName: userName,
                role: role,
                department: department,
                designation: designation,
                emailId: emailId,
                userTypeFk: userTypeFk,
                lastOnlineLogin: lastOnlineLogin,
                sessionJson: sessionJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String userName,
                required String role,
                required String department,
                Value<String> designation = const Value.absent(),
                Value<String> emailId = const Value.absent(),
                Value<String> userTypeFk = const Value.absent(),
                required DateTime lastOnlineLogin,
                required String sessionJson,
                Value<int> rowid = const Value.absent(),
              }) => SessionSnapshotsCompanion.insert(
                userId: userId,
                userName: userName,
                role: role,
                department: department,
                designation: designation,
                emailId: emailId,
                userTypeFk: userTypeFk,
                lastOnlineLogin: lastOnlineLogin,
                sessionJson: sessionJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionSnapshotsTable, SessionSnapshot>(table),
                  BaseReferences<
                    _$OfflineDatabase,
                    $SessionSnapshotsTable,
                    SessionSnapshot
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $SessionSnapshotsTable,
      SessionSnapshot,
      $$SessionSnapshotsTableFilterComposer,
      $$SessionSnapshotsTableOrderingComposer,
      $$SessionSnapshotsTableAnnotationComposer,
      $$SessionSnapshotsTableCreateCompanionBuilder,
      $$SessionSnapshotsTableUpdateCompanionBuilder,
      (
        SessionSnapshot,
        BaseReferences<
          _$OfflineDatabase,
          $SessionSnapshotsTable,
          SessionSnapshot
        >,
      ),
      SessionSnapshot,
      PrefetchHooks Function()
    >;
typedef $$SyncMetasTableCreateCompanionBuilder =
    SyncMetasCompanion Function({
      required String userId,
      required String module,
      Value<DateTime?> lastSuccessAt,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$SyncMetasTableUpdateCompanionBuilder =
    SyncMetasCompanion Function({
      Value<String> userId,
      Value<String> module,
      Value<DateTime?> lastSuccessAt,
      Value<String?> lastError,
      Value<int> rowid,
    });

class $$SyncMetasTableFilterComposer
    extends Composer<_$OfflineDatabase, $SyncMetasTable> {
  $$SyncMetasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSuccessAt => $composableBuilder(
    column: $table.lastSuccessAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncMetasTableOrderingComposer
    extends Composer<_$OfflineDatabase, $SyncMetasTable> {
  $$SyncMetasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSuccessAt => $composableBuilder(
    column: $table.lastSuccessAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncMetasTableAnnotationComposer
    extends Composer<_$OfflineDatabase, $SyncMetasTable> {
  $$SyncMetasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get module =>
      $composableBuilder(column: $table.module, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSuccessAt => $composableBuilder(
    column: $table.lastSuccessAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$SyncMetasTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $SyncMetasTable,
          SyncMeta,
          $$SyncMetasTableFilterComposer,
          $$SyncMetasTableOrderingComposer,
          $$SyncMetasTableAnnotationComposer,
          $$SyncMetasTableCreateCompanionBuilder,
          $$SyncMetasTableUpdateCompanionBuilder,
          (
            SyncMeta,
            BaseReferences<_$OfflineDatabase, $SyncMetasTable, SyncMeta>,
          ),
          SyncMeta,
          PrefetchHooks Function()
        > {
  $$SyncMetasTableTableManager(_$OfflineDatabase db, $SyncMetasTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> module = const Value.absent(),
                Value<DateTime?> lastSuccessAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetasCompanion(
                userId: userId,
                module: module,
                lastSuccessAt: lastSuccessAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String module,
                Value<DateTime?> lastSuccessAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncMetasCompanion.insert(
                userId: userId,
                module: module,
                lastSuccessAt: lastSuccessAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncMetasTable, SyncMeta>(table),
                  BaseReferences<_$OfflineDatabase, $SyncMetasTable, SyncMeta>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncMetasTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $SyncMetasTable,
      SyncMeta,
      $$SyncMetasTableFilterComposer,
      $$SyncMetasTableOrderingComposer,
      $$SyncMetasTableAnnotationComposer,
      $$SyncMetasTableCreateCompanionBuilder,
      $$SyncMetasTableUpdateCompanionBuilder,
      (SyncMeta, BaseReferences<_$OfflineDatabase, $SyncMetasTable, SyncMeta>),
      SyncMeta,
      PrefetchHooks Function()
    >;
typedef $$CachedRecordsTableCreateCompanionBuilder =
    CachedRecordsCompanion Function({
      Value<int> id,
      required String module,
      required String serverId,
      required String userId,
      required String json,
      required DateTime updatedAt,
    });
typedef $$CachedRecordsTableUpdateCompanionBuilder =
    CachedRecordsCompanion Function({
      Value<int> id,
      Value<String> module,
      Value<String> serverId,
      Value<String> userId,
      Value<String> json,
      Value<DateTime> updatedAt,
    });

class $$CachedRecordsTableFilterComposer
    extends Composer<_$OfflineDatabase, $CachedRecordsTable> {
  $$CachedRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedRecordsTableOrderingComposer
    extends Composer<_$OfflineDatabase, $CachedRecordsTable> {
  $$CachedRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedRecordsTableAnnotationComposer
    extends Composer<_$OfflineDatabase, $CachedRecordsTable> {
  $$CachedRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get module =>
      $composableBuilder(column: $table.module, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedRecordsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $CachedRecordsTable,
          CachedRecord,
          $$CachedRecordsTableFilterComposer,
          $$CachedRecordsTableOrderingComposer,
          $$CachedRecordsTableAnnotationComposer,
          $$CachedRecordsTableCreateCompanionBuilder,
          $$CachedRecordsTableUpdateCompanionBuilder,
          (
            CachedRecord,
            BaseReferences<
              _$OfflineDatabase,
              $CachedRecordsTable,
              CachedRecord
            >,
          ),
          CachedRecord,
          PrefetchHooks Function()
        > {
  $$CachedRecordsTableTableManager(
    _$OfflineDatabase db,
    $CachedRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> module = const Value.absent(),
                Value<String> serverId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> json = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CachedRecordsCompanion(
                id: id,
                module: module,
                serverId: serverId,
                userId: userId,
                json: json,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String module,
                required String serverId,
                required String userId,
                required String json,
                required DateTime updatedAt,
              }) => CachedRecordsCompanion.insert(
                id: id,
                module: module,
                serverId: serverId,
                userId: userId,
                json: json,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedRecordsTable, CachedRecord>(table),
                  BaseReferences<
                    _$OfflineDatabase,
                    $CachedRecordsTable,
                    CachedRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $CachedRecordsTable,
      CachedRecord,
      $$CachedRecordsTableFilterComposer,
      $$CachedRecordsTableOrderingComposer,
      $$CachedRecordsTableAnnotationComposer,
      $$CachedRecordsTableCreateCompanionBuilder,
      $$CachedRecordsTableUpdateCompanionBuilder,
      (
        CachedRecord,
        BaseReferences<_$OfflineDatabase, $CachedRecordsTable, CachedRecord>,
      ),
      CachedRecord,
      PrefetchHooks Function()
    >;
typedef $$DraftsTableCreateCompanionBuilder =
    DraftsCompanion Function({
      required String clientUuid,
      required String userId,
      required String module,
      required String serverRfiId,
      Value<String?> expectedStatus,
      required String payloadJson,
      required String state,
      Value<String?> serverMessage,
      required DateTime updatedAt,
      Value<DateTime?> syncedAt,
      Value<String?> serverId,
      Value<int> rowid,
    });
typedef $$DraftsTableUpdateCompanionBuilder =
    DraftsCompanion Function({
      Value<String> clientUuid,
      Value<String> userId,
      Value<String> module,
      Value<String> serverRfiId,
      Value<String?> expectedStatus,
      Value<String> payloadJson,
      Value<String> state,
      Value<String?> serverMessage,
      Value<DateTime> updatedAt,
      Value<DateTime?> syncedAt,
      Value<String?> serverId,
      Value<int> rowid,
    });

class $$DraftsTableFilterComposer
    extends Composer<_$OfflineDatabase, $DraftsTable> {
  $$DraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverRfiId => $composableBuilder(
    column: $table.serverRfiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expectedStatus => $composableBuilder(
    column: $table.expectedStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverMessage => $composableBuilder(
    column: $table.serverMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DraftsTableOrderingComposer
    extends Composer<_$OfflineDatabase, $DraftsTable> {
  $$DraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get module => $composableBuilder(
    column: $table.module,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverRfiId => $composableBuilder(
    column: $table.serverRfiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expectedStatus => $composableBuilder(
    column: $table.expectedStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverMessage => $composableBuilder(
    column: $table.serverMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftsTableAnnotationComposer
    extends Composer<_$OfflineDatabase, $DraftsTable> {
  $$DraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get module =>
      $composableBuilder(column: $table.module, builder: (column) => column);

  GeneratedColumn<String> get serverRfiId => $composableBuilder(
    column: $table.serverRfiId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expectedStatus => $composableBuilder(
    column: $table.expectedStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get serverMessage => $composableBuilder(
    column: $table.serverMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);
}

class $$DraftsTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $DraftsTable,
          Draft,
          $$DraftsTableFilterComposer,
          $$DraftsTableOrderingComposer,
          $$DraftsTableAnnotationComposer,
          $$DraftsTableCreateCompanionBuilder,
          $$DraftsTableUpdateCompanionBuilder,
          (Draft, BaseReferences<_$OfflineDatabase, $DraftsTable, Draft>),
          Draft,
          PrefetchHooks Function()
        > {
  $$DraftsTableTableManager(_$OfflineDatabase db, $DraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clientUuid = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> module = const Value.absent(),
                Value<String> serverRfiId = const Value.absent(),
                Value<String?> expectedStatus = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> serverMessage = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion(
                clientUuid: clientUuid,
                userId: userId,
                module: module,
                serverRfiId: serverRfiId,
                expectedStatus: expectedStatus,
                payloadJson: payloadJson,
                state: state,
                serverMessage: serverMessage,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                serverId: serverId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientUuid,
                required String userId,
                required String module,
                required String serverRfiId,
                Value<String?> expectedStatus = const Value.absent(),
                required String payloadJson,
                required String state,
                Value<String?> serverMessage = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion.insert(
                clientUuid: clientUuid,
                userId: userId,
                module: module,
                serverRfiId: serverRfiId,
                expectedStatus: expectedStatus,
                payloadJson: payloadJson,
                state: state,
                serverMessage: serverMessage,
                updatedAt: updatedAt,
                syncedAt: syncedAt,
                serverId: serverId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftsTable, Draft>(table),
                  BaseReferences<_$OfflineDatabase, $DraftsTable, Draft>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $DraftsTable,
      Draft,
      $$DraftsTableFilterComposer,
      $$DraftsTableOrderingComposer,
      $$DraftsTableAnnotationComposer,
      $$DraftsTableCreateCompanionBuilder,
      $$DraftsTableUpdateCompanionBuilder,
      (Draft, BaseReferences<_$OfflineDatabase, $DraftsTable, Draft>),
      Draft,
      PrefetchHooks Function()
    >;
typedef $$DraftFilesTableCreateCompanionBuilder =
    DraftFilesCompanion Function({
      Value<int> id,
      required String draftId,
      required String localPath,
      required String fileName,
      required String kind,
      required String uploadState,
    });
typedef $$DraftFilesTableUpdateCompanionBuilder =
    DraftFilesCompanion Function({
      Value<int> id,
      Value<String> draftId,
      Value<String> localPath,
      Value<String> fileName,
      Value<String> kind,
      Value<String> uploadState,
    });

class $$DraftFilesTableFilterComposer
    extends Composer<_$OfflineDatabase, $DraftFilesTable> {
  $$DraftFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uploadState => $composableBuilder(
    column: $table.uploadState,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DraftFilesTableOrderingComposer
    extends Composer<_$OfflineDatabase, $DraftFilesTable> {
  $$DraftFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draftId => $composableBuilder(
    column: $table.draftId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadState => $composableBuilder(
    column: $table.uploadState,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftFilesTableAnnotationComposer
    extends Composer<_$OfflineDatabase, $DraftFilesTable> {
  $$DraftFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get draftId =>
      $composableBuilder(column: $table.draftId, builder: (column) => column);

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get uploadState => $composableBuilder(
    column: $table.uploadState,
    builder: (column) => column,
  );
}

class $$DraftFilesTableTableManager
    extends
        RootTableManager<
          _$OfflineDatabase,
          $DraftFilesTable,
          DraftFile,
          $$DraftFilesTableFilterComposer,
          $$DraftFilesTableOrderingComposer,
          $$DraftFilesTableAnnotationComposer,
          $$DraftFilesTableCreateCompanionBuilder,
          $$DraftFilesTableUpdateCompanionBuilder,
          (
            DraftFile,
            BaseReferences<_$OfflineDatabase, $DraftFilesTable, DraftFile>,
          ),
          DraftFile,
          PrefetchHooks Function()
        > {
  $$DraftFilesTableTableManager(_$OfflineDatabase db, $DraftFilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> draftId = const Value.absent(),
                Value<String> localPath = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> uploadState = const Value.absent(),
              }) => DraftFilesCompanion(
                id: id,
                draftId: draftId,
                localPath: localPath,
                fileName: fileName,
                kind: kind,
                uploadState: uploadState,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String draftId,
                required String localPath,
                required String fileName,
                required String kind,
                required String uploadState,
              }) => DraftFilesCompanion.insert(
                id: id,
                draftId: draftId,
                localPath: localPath,
                fileName: fileName,
                kind: kind,
                uploadState: uploadState,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftFilesTable, DraftFile>(table),
                  BaseReferences<
                    _$OfflineDatabase,
                    $DraftFilesTable,
                    DraftFile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DraftFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$OfflineDatabase,
      $DraftFilesTable,
      DraftFile,
      $$DraftFilesTableFilterComposer,
      $$DraftFilesTableOrderingComposer,
      $$DraftFilesTableAnnotationComposer,
      $$DraftFilesTableCreateCompanionBuilder,
      $$DraftFilesTableUpdateCompanionBuilder,
      (
        DraftFile,
        BaseReferences<_$OfflineDatabase, $DraftFilesTable, DraftFile>,
      ),
      DraftFile,
      PrefetchHooks Function()
    >;

class $OfflineDatabaseManager {
  final _$OfflineDatabase _db;
  $OfflineDatabaseManager(this._db);
  $$SessionSnapshotsTableTableManager get sessionSnapshots =>
      $$SessionSnapshotsTableTableManager(_db, _db.sessionSnapshots);
  $$SyncMetasTableTableManager get syncMetas =>
      $$SyncMetasTableTableManager(_db, _db.syncMetas);
  $$CachedRecordsTableTableManager get cachedRecords =>
      $$CachedRecordsTableTableManager(_db, _db.cachedRecords);
  $$DraftsTableTableManager get drafts =>
      $$DraftsTableTableManager(_db, _db.drafts);
  $$DraftFilesTableTableManager get draftFiles =>
      $$DraftFilesTableTableManager(_db, _db.draftFiles);
}

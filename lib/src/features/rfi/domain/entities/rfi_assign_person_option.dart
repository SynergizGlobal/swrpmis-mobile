/// One row from `GET /rfi/engineer-names` for Change Executive.
class RfiAssignPersonOption {
  const RfiAssignPersonOption({
    required this.userId,
    required this.username,
    required this.department,
  });

  final String userId;
  final String username;
  final String department;

  /// Web dropdown label: `{userId} - {username}`.
  String get label {
    final String id = userId.trim();
    final String name = username.trim();
    if (id.isEmpty) {
      return name;
    }
    if (name.isEmpty) {
      return id;
    }
    return '$id - $name';
  }

  @override
  bool operator ==(Object other) {
    return other is RfiAssignPersonOption && other.userId == userId;
  }

  @override
  int get hashCode => userId.hashCode;

  factory RfiAssignPersonOption.fromJson(Map<String, dynamic> json) {
    return RfiAssignPersonOption(
      userId: _text(json['userId'] ?? json['clientUserId']),
      username: _text(
        json['username'] ??
            json['userName'] ??
            json['name'] ??
            json['assignedPersonClient'],
      ),
      department: _text(
        json['department'] ?? json['clientDepartment'],
      ),
    );
  }
}

String _text(Object? value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

/// Response from `GET /rfi/home-access`.
class RfiHomeAccess {
  const RfiHomeAccess({
    required this.engineer,
    required this.hasValidationPageAccess,
    required this.cardAccess,
  });

  final String engineer;
  final bool hasValidationPageAccess;
  final Map<String, bool> cardAccess;

  bool allows(String accessKey) => cardAccess[accessKey] == true;

  factory RfiHomeAccess.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> root = _unwrap(json);
    return RfiHomeAccess(
      engineer: _text(root['engineer']),
      hasValidationPageAccess: _bool(root['hasValidationPageAccess']),
      cardAccess: _cardAccess(root['cardAccess']),
    );
  }
}

Map<String, dynamic> _unwrap(Map<String, dynamic> json) {
  final Object? nested = json['data'] ?? json['result'];
  if (nested is Map) {
    return Map<String, dynamic>.from(nested);
  }
  return json;
}

Map<String, bool> _cardAccess(Object? value) {
  if (value is! Map) {
    return const <String, bool>{};
  }
  final Map<String, bool> out = <String, bool>{};
  value.forEach((Object? key, Object? raw) {
    final String name = key.toString().trim();
    if (name.isEmpty) {
      return;
    }
    out[name] = _bool(raw);
  });
  return out;
}

bool _bool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final String text = value.trim().toLowerCase();
    return text == 'true' || text == '1' || text == 'yes';
  }
  return false;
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

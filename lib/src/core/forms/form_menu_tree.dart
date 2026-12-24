import 'package:flutter/foundation.dart';

class FormMenuNode {
  const FormMenuNode({
    required this.formId,
    required this.formName,
    required this.webFormUrl,
    required this.mobileFormUrl,
    required this.priority,
    required this.children,
  });

  final String formId;
  final String formName;
  final String webFormUrl;
  final String mobileFormUrl;
  final num? priority;
  final List<FormMenuNode> children;

  bool get isExpandable => children.isNotEmpty;
}

List<FormMenuNode> parseFormMenu(
  List<Map<String, dynamic>> items, {
  bool includeNullDisplayInMobile = false,
  bool promoteParentsWithMobileChildren = false,
}) {
  final List<FormMenuNode> forms = <FormMenuNode>[];
  for (final Map<String, dynamic> item in items) {
    final FormMenuNode? node = _visibleParent(
      item,
      includeNullDisplayInMobile: includeNullDisplayInMobile,
      promoteParentsWithMobileChildren: promoteParentsWithMobileChildren,
    );
    if (node != null) {
      forms.add(node);
    }
  }
  forms.sort(_compareNodes);
  return forms;
}

FormMenuNode? _visibleParent(
  Map<String, dynamic> json, {
  required bool includeNullDisplayInMobile,
  required bool promoteParentsWithMobileChildren,
}) {
  final List<FormMenuNode> children = _childrenFromSubMenu(
    json,
    includeNullDisplayInMobile: includeNullDisplayInMobile,
  );
  if (!_isListed(
    json,
    includeNullDisplayInMobile: includeNullDisplayInMobile,
  )) {
    if (!promoteParentsWithMobileChildren || children.isEmpty) {
      return null;
    }
    return _node(json, children);
  }
  return _node(json, children);
}

List<FormMenuNode> _childrenFromSubMenu(
  Map<String, dynamic> json, {
  required bool includeNullDisplayInMobile,
}) {
  final List<FormMenuNode> children = <FormMenuNode>[];
  for (final Map<String, dynamic> child in _maps(json['formsSubMenu'])) {
    // Unset displayInMobile on submenu rows inherits visibility from the parent.
    final FormMenuNode? node = _visibleChild(
      child,
      includeNullDisplayInMobile: true,
    );
    if (node != null) {
      children.add(node);
    }
  }
  children.sort(_compareNodes);
  return children;
}

FormMenuNode? _visibleChild(
  Map<String, dynamic> json, {
  required bool includeNullDisplayInMobile,
}) {
  if (!_isListed(
    json,
    includeNullDisplayInMobile: includeNullDisplayInMobile,
  )) {
    return null;
  }
  final List<FormMenuNode> nested = <FormMenuNode>[];
  for (final Map<String, dynamic> item in _maps(json['formsSubMenuLevel2'])) {
    if (!_isListed(
      item,
      includeNullDisplayInMobile: includeNullDisplayInMobile,
    )) {
      continue;
    }
    nested.add(_node(item, const <FormMenuNode>[]));
  }
  nested.sort(_compareNodes);
  return _node(json, nested);
}

FormMenuNode _node(Map<String, dynamic> json, List<FormMenuNode> children) {
  return FormMenuNode(
    formId: _id(json['formId']),
    formName: _text(json['formName']),
    webFormUrl: _text(json['webFormUrl']),
    mobileFormUrl: _text(json['mobileFormUrl']),
    priority: _priority(json['priority']),
    children: children,
  );
}

bool _isListed(
  Map<String, dynamic> json, {
  required bool includeNullDisplayInMobile,
}) {
  if (_text(json['statusId']).toLowerCase() != 'active') {
    return false;
  }
  // Debug/profile only: surface Activity Register even when
  // display_in_mobile=No so QA can open the native module before the form
  // table flag is flipped. Release builds keep normal filtering.
  if (!kReleaseMode && _isActivityRegisterMenuRow(json)) {
    return true;
  }
  return _displayInMobile(
    json['displayInMobile'],
    includeNull: includeNullDisplayInMobile,
  );
}

bool _isActivityRegisterMenuRow(Map<String, dynamic> json) {
  for (final String key in <String>[
    _compactMenuKey(json['webFormUrl']),
    _compactMenuKey(json['mobileFormUrl']),
    _compactMenuKey(json['formName']),
  ]) {
    if (key == 'activityregister') {
      return true;
    }
  }
  return false;
}

String _compactMenuKey(Object? value) {
  return _text(value).toLowerCase().replaceAll(RegExp(r'[-_\s/]'), '');
}

bool _displayInMobile(Object? value, {required bool includeNull}) {
  if (value is bool) {
    return value;
  }
  final String text = _text(value);
  if (text.isEmpty) {
    // Null / blank / "null" string — unset mobile flag.
    return includeNull;
  }
  return text.toLowerCase() == 'yes';
}

int _compareNodes(FormMenuNode a, FormMenuNode b) {
  final num? left = a.priority;
  final num? right = b.priority;
  if (left == null && right != null) {
    return 1;
  }
  if (left != null && right == null) {
    return -1;
  }
  if (left != null && right != null) {
    final int byPriority = left.compareTo(right);
    if (byPriority != 0) {
      return byPriority;
    }
  }
  final int byName = a.formName.toLowerCase().compareTo(
    b.formName.toLowerCase(),
  );
  if (byName != 0) {
    return byName;
  }
  return a.formName.compareTo(b.formName);
}

List<Map<String, dynamic>> _maps(Object? value) {
  if (value is! List) {
    return const <Map<String, dynamic>>[];
  }
  return value
      .whereType<Map>()
      .map((Map item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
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

String _id(Object? value) {
  final String text = _text(value);
  final num? number = num.tryParse(text);
  if (number != null && number == number.roundToDouble()) {
    return number.toInt().toString();
  }
  return text;
}

num? _priority(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    if (value.isNaN) {
      return null;
    }
    return value;
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return null;
  }
  return num.tryParse(text);
}

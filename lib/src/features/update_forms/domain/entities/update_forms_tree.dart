import 'package:swr_pmis_mobile/src/core/forms/form_menu_tree.dart';
import 'package:swr_pmis_mobile/src/features/update_forms/domain/update_forms_visibility.dart';

class UpdateFormsTree {
  const UpdateFormsTree({required this.forms});

  final List<FormMenuNode> forms;

  bool get isEmpty => forms.isEmpty;

  factory UpdateFormsTree.fromApi(List<Map<String, dynamic>> items) {
    return UpdateFormsTree(
      forms: filterHiddenUpdateForms(
        parseFormMenu(
          nestUpdateFormOrphans(items),
          promoteParentsWithMobileChildren: true,
        ),
      ),
    );
  }
}

/// Some getUpdateForms payloads list submenu rows at the root with [parentId]
/// set (e.g. Activity Register under Execution & Monitoring). Attach them to
/// the parent's [formsSubMenu] before building the tree.
List<Map<String, dynamic>> nestUpdateFormOrphans(
  List<Map<String, dynamic>> items,
) {
  final List<Map<String, dynamic>> roots = <Map<String, dynamic>>[
    for (final Map<String, dynamic> row in items)
      Map<String, dynamic>.from(row),
  ];

  final Map<String, Map<String, dynamic>> byFormId =
      <String, Map<String, dynamic>>{};

  void indexSubtree(List<Map<String, dynamic>> nodes) {
    for (final Map<String, dynamic> node in nodes) {
      final String formId = _updateFormId(node['formId']);
      if (formId.isNotEmpty) {
        byFormId[formId] = node;
      }
      indexSubtree(_updateFormSubMenus(node));
    }
  }

  indexSubtree(roots);

  final List<Map<String, dynamic>> topLevel = <Map<String, dynamic>>[];
  for (final Map<String, dynamic> row in roots) {
    final String formId = _updateFormId(row['formId']);
    final String parentId = _updateFormId(row['parentId']);
    if (parentId.isNotEmpty &&
        parentId != formId &&
        byFormId.containsKey(parentId)) {
      final Map<String, dynamic> parent = byFormId[parentId]!;
      final List<Map<String, dynamic>> subMenus = List<Map<String, dynamic>>.from(
        _updateFormSubMenus(parent),
      );
      final bool alreadyNested = subMenus.any(
        (Map<String, dynamic> child) =>
            _updateFormId(child['formId']) == formId,
      );
      if (!alreadyNested) {
        subMenus.add(Map<String, dynamic>.from(row));
        parent['formsSubMenu'] = subMenus;
      }
      continue;
    }
    topLevel.add(row);
  }
  return topLevel;
}

List<Map<String, dynamic>> _updateFormSubMenus(Map<String, dynamic> json) {
  final Object? raw = json['formsSubMenu'];
  if (raw is! List) {
    return const <Map<String, dynamic>>[];
  }
  return raw
      .whereType<Map>()
      .map((Map item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

String _updateFormId(Object? value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  final num? number = num.tryParse(text);
  if (number != null && number == number.roundToDouble()) {
    return number.toInt().toString();
  }
  return text;
}

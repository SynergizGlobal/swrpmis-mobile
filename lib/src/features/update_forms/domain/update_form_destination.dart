import 'package:swr_pmis_mobile/src/core/forms/form_menu_tree.dart';
import 'package:swr_pmis_mobile/src/core/navigation/module_catalog.dart';

const Map<String, String> _updateFormAliases = <String, String>{
  // Add Project (webFormUrl: project) → Projects list.
  'project': 'works-projects',
  'addproject': 'works-projects',
  // Add Structure (webFormUrl: structure) → Structures list.
  'structure': 'works-structures',
  'addstructure': 'works-structures',
  // Update Structure (webFormUrl: structure-form) → Structure Form list.
  'structureform': 'forms-structure-form',
  'structure-form': 'forms-structure-form',
  'updatestructure': 'forms-structure-form',
  // Contracts / Tenders.
  'contract': 'forms-contracts',
  'contracts': 'forms-contracts',
  'addcontract': 'forms-contracts',
  'contractstenders': 'forms-contracts',
  'qualitytestregister': 'forms-quality-test-register',
  'testregister': 'forms-quality-test-register',
  'testobligations': 'forms-quality-test-register',
  'ncrobservations': 'forms-quality-ncr-observations',
  'ncrobservation': 'forms-quality-ncr-observations',
  // Contractor (webFormUrl: contractor) → Contractors list.
  'contractor': 'forms-contractors',
  'contractors': 'forms-contractors',
  'addcontractor': 'forms-contractors',
  // Structure P6 Updates (webFormUrl: structure-p6-updates / p6-new-data).
  'structurep6updates': 'forms-p6',
  'structure-p6-updates': 'forms-p6',
  'p6newdata': 'forms-p6',
  'p6-new-data': 'forms-p6',
  'p6': 'forms-p6',
  'activityregister': 'forms-activity-register',
  'activity-register': 'forms-activity-register',
  'activityregistermobile': 'forms-activity-register',
  'materialreceipts': 'forms-quality',
  'material-receipts': 'forms-quality',
};

String? updateFormRouteName(FormMenuNode node) {
  if (node.isExpandable) {
    return null;
  }

  final String url = _segment(node.webFormUrl);
  final String compactUrl = _compact(url);
  final String mobileUrl = _segment(node.mobileFormUrl);
  final String compactMobileUrl = _compact(mobileUrl);
  final String name = node.formName.trim().toLowerCase();
  final String compactName = _compact(name);

  for (final String key in <String>[
    compactUrl,
    url,
    compactMobileUrl,
    mobileUrl,
    compactName,
    name,
  ]) {
    if (key.isEmpty) {
      continue;
    }
    final String? aliased = _updateFormAliases[key];
    if (aliased != null) {
      return aliased;
    }
  }

  for (final AppModule module in ModuleCatalog.routable) {
    final String id = module.id.trim().toLowerCase();
    final String path = _segment(module.routePath);
    final String compactId = _compact(id);
    final String compactPath = _compact(path);
    final String title = module.title.trim().toLowerCase();
    final String compactTitle = _compact(title);
    if (_urlMatchesModule(
      url: url,
      compactUrl: compactUrl,
      id: id,
      path: path,
      compactId: compactId,
      compactPath: compactPath,
    )) {
      return module.routeName;
    }
    if (_urlMatchesModule(
      url: mobileUrl,
      compactUrl: compactMobileUrl,
      id: id,
      path: path,
      compactId: compactId,
      compactPath: compactPath,
    )) {
      return module.routeName;
    }
    if (name.isNotEmpty && (name == title || compactName == compactTitle)) {
      return module.routeName;
    }
  }
  return null;
}

bool _urlMatchesModule({
  required String url,
  required String compactUrl,
  required String id,
  required String path,
  required String compactId,
  required String compactPath,
}) {
  if (url.isEmpty && compactUrl.isEmpty) {
    return false;
  }
  return (url.isNotEmpty && (url == id || url == path)) ||
      (compactUrl.isNotEmpty &&
          (compactUrl == compactId || compactUrl == compactPath));
}

String _segment(String value) {
  final String trimmed = value.trim().toLowerCase();
  if (trimmed.isEmpty) {
    return '';
  }
  final List<String> parts = trimmed
      .split('/')
      .where((String part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) {
    return '';
  }
  return parts.last;
}

String _compact(String value) {
  return value.replaceAll(RegExp(r'[-_\s]'), '');
}

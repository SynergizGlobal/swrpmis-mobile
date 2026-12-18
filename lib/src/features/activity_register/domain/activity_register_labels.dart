import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';

final DateFormat _activityRegisterDate = DateFormat('dd-MMM-yyyy');
final DateFormat _activityRegisterDateTime = DateFormat('dd-MMM-yyyy HH:mm');

/// Display labels for linked / clearable RFI statuses (web Activity Register).
String activityRegisterRfiStatusLabel(String status) {
  final String key = status.trim().toUpperCase();
  return switch (key) {
    'INSPECTION_DONE' => 'Closed',
    'VALIDATION_PENDING' => 'Validation Pending',
    'REJECTED' => 'Rejected',
    _ => status.trim().isEmpty ? '—' : status.trim(),
  };
}

String activityRegisterRevisionActionLabel(String action) {
  final String key = action.trim().toUpperCase();
  return switch (key) {
    'CREATE' => 'Create',
    'EDIT' => 'Edit',
    'DELETE' => 'Delete',
    'CLEAR_ACTUALS' => 'Clear Actuals',
    _ => action.trim().isEmpty ? '—' : action.trim(),
  };
}

/// Fate label shown on Clear Actuals rows (web Action After Clearing).
///
/// Partial + selected / Full → Clear. Partial + not selected → Keep Valid.
String activityRegisterClearFateLabel({
  required bool selected,
  String source = '',
  int otherActivities = 0,
}) {
  // source / otherActivities kept for call-site compatibility; web UI shows
  // only Clear vs Keep Valid on the Action After Clearing column.
  return selected ? 'Clear' : 'Keep Valid';
}

/// Confirmation before POST clear-actuals.
String activityRegisterClearActualsConfirmMessage({
  required ActivityClearType clearType,
  required int selectedCount,
}) {
  if (clearType == ActivityClearType.full) {
    return 'Clear the actuals of all RFI record(s)?';
  }
  return 'Clear the actuals of $selectedCount selected RFI record(s)?';
}

/// Qty cells on Clear Actuals: grouped thousands, always two decimals.
String activityRegisterGroupedQuantity(num value, {int decimals = 2}) {
  final bool negative = value < 0;
  final String fixed = (negative ? -value : value).toStringAsFixed(decimals);
  final int dot = fixed.indexOf('.');
  final String whole = dot < 0 ? fixed : fixed.substring(0, dot);
  final String fraction = dot < 0 ? '' : fixed.substring(dot);
  final StringBuffer grouped = StringBuffer();
  for (int index = 0; index < whole.length; index++) {
    final int remaining = whole.length - index;
    if (index > 0 && remaining % 3 == 0) {
      grouped.write(',');
    }
    grouped.write(whole[index]);
  }
  grouped.write(fraction);
  final String text = grouped.toString();
  return negative ? '-$text' : text;
}

/// Web list dates look like `28-Mar-2027`.
String activityRegisterDisplayDate(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '—';
  }
  final DateTime? parsed = DateTime.tryParse(text);
  if (parsed == null) {
    return text;
  }
  return _activityRegisterDate.format(parsed);
}

/// Web list timestamps look like `13-Aug-2026 12:53`.
String activityRegisterDisplayDateTime(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '—';
  }
  final DateTime? parsed = DateTime.tryParse(text);
  if (parsed == null) {
    return text;
  }
  return _activityRegisterDateTime.format(parsed);
}

String activityRegisterDisplayValue(String? raw) {
  final String text = (raw ?? '').trim();
  if (text.isEmpty) {
    return '—';
  }
  // Values that look like ISO dates are formatted for readability.
  if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)) {
    if (text.contains('T') || text.length > 10) {
      return activityRegisterDisplayDateTime(text);
    }
    return activityRegisterDisplayDate(text);
  }
  return text;
}

String activityRegisterQuantityLabel(num? value, {int decimals = 2}) {
  if (value == null) {
    return '—';
  }
  return value.toStringAsFixed(decimals);
}

/// Web list scope, for example 2362.5 → `2,362.5`.
String activityRegisterScopeLabel(num? value) {
  if (value == null) {
    return '—';
  }
  final bool negative = value < 0;
  final String fixed = (negative ? -value : value).toStringAsFixed(3);
  final int dot = fixed.indexOf('.');
  final String whole = dot < 0 ? fixed : fixed.substring(0, dot);
  final String fraction = dot < 0
      ? ''
      : fixed.substring(dot + 1).replaceFirst(RegExp(r'0+$'), '');
  final StringBuffer grouped = StringBuffer();
  for (int index = 0; index < whole.length; index++) {
    final int remaining = whole.length - index;
    if (index > 0 && remaining % 3 == 0) {
      grouped.write(',');
    }
    grouped.write(whole[index]);
  }
  if (fraction.isNotEmpty) {
    grouped
      ..write('.')
      ..write(fraction);
  }
  final String text = grouped.toString();
  return negative ? '-$text' : text;
}

/// Web dialogs show a hyphen when a value is missing.
String activityRegisterShownText(String? raw) {
  final String text = (raw ?? '').trim();
  if (text.isEmpty || text == '—' || text.toLowerCase() == 'null') {
    return '-';
  }
  return text;
}

String activityRegisterShownDate(String raw) {
  return activityRegisterShownText(activityRegisterDisplayDate(raw));
}

String activityRegisterShownDateTime(String raw) {
  return activityRegisterShownText(activityRegisterDisplayDateTime(raw));
}

/// Audit values stay as returned text. Strings that are ISO dates are formatted.
String activityRegisterShownValue(String? raw) {
  return activityRegisterShownText(activityRegisterDisplayValue(raw));
}

/// Grouped scope, or `-` when the API sent null.
String activityRegisterShownScope(num? value) {
  if (value == null) {
    return '-';
  }
  return activityRegisterScopeLabel(value);
}

/// `0.00 %`. Uses [ActivityRow.completionPercent] (0 when scope is empty).
String activityRegisterCompletionLabel(ActivityRow activity) {
  return '${activity.completionPercent.toStringAsFixed(2)} %';
}

/// `2,362.7 Cum`. A missing unit is omitted.
String activityRegisterQuantityWithUnit(num value, String unit) {
  final String amount = activityRegisterScopeLabel(value);
  final String trimmed = unit.trim();
  if (trimmed.isEmpty) {
    return amount;
  }
  return '$amount $trimmed';
}

/// `Blanketing (CH 25400 to CH 26000)`.
String activityRegisterComponentSummary({
  required String component,
  required String componentId,
}) {
  final String name = component.trim();
  final String id = componentId.trim();
  if (name.isEmpty && id.isEmpty) {
    return '-';
  }
  if (id.isEmpty) {
    return name;
  }
  if (name.isEmpty) {
    return id;
  }
  return '$name ($id)';
}

/// Scope text for the edit field: no thousands separators or trailing zeros.
String activityRegisterScopeInput(num? value) {
  if (value == null) {
    return '';
  }
  final String raw = value.toString();
  if (raw.contains('e') || raw.contains('E') || !raw.contains('.')) {
    return raw;
  }
  String text = raw.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

/// Web footer, for example `Showing 1 – 10 of 4915 entries`.
String activityRegisterEntriesLabel({
  required int from,
  required int to,
  required int total,
}) {
  if (total <= 0) {
    return 'Showing 0 – 0 of 0 entries';
  }
  return 'Showing $from – $to of $total entries';
}

bool activityRegisterMatchesSearch(ActivitySearchFields fields, String query) {
  final String q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return true;
  }
  for (final String part in <String>[
    fields.taskCode,
    fields.component,
    fields.componentId,
    fields.activityName,
    fields.unit,
  ]) {
    if (part.toLowerCase().contains(q)) {
      return true;
    }
  }
  return false;
}

class ActivitySearchFields {
  const ActivitySearchFields({
    required this.taskCode,
    required this.component,
    required this.componentId,
    required this.activityName,
    required this.unit,
  });

  final String taskCode;
  final String component;
  final String componentId;
  final String activityName;
  final String unit;
}

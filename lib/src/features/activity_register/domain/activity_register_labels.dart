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

/// Fate label shown on Clear Actuals rows (web copy).
String activityRegisterClearFateLabel({
  required bool selected,
  required String source,
  required int otherActivities,
}) {
  if (!selected) {
    return 'Keep Valid';
  }
  final String sourceKey = source.trim().toUpperCase();
  if (sourceKey != 'RFI') {
    return 'Clear';
  }
  if (otherActivities > 0) {
    return 'Clear (RFI kept)';
  }
  return 'Reject (Clear)';
}

String activityRegisterDisplayDate(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '—';
  }
  final DateTime? parsed = DateTime.tryParse(text);
  if (parsed == null) {
    return text;
  }
  final String day = parsed.day.toString().padLeft(2, '0');
  final String month = parsed.month.toString().padLeft(2, '0');
  return '$day/$month/${parsed.year}';
}

String activityRegisterDisplayDateTime(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '—';
  }
  final DateTime? parsed = DateTime.tryParse(text);
  if (parsed == null) {
    return text;
  }
  final String day = parsed.day.toString().padLeft(2, '0');
  final String month = parsed.month.toString().padLeft(2, '0');
  final String hour = parsed.hour.toString().padLeft(2, '0');
  final String minute = parsed.minute.toString().padLeft(2, '0');
  return '$day/$month/${parsed.year} $hour:$minute';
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

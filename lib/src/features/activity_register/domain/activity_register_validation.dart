import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';

const int activityRegisterReasonMaxLength = 500;

const String activityRegisterNoChangesMessage = 'No changes made';

/// `yyyy-MM-dd` from an activity-register date, keeping the API calendar day.
String activityRegisterApiDay(String raw) {
  final String text = raw.trim();
  final Match? match = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(text);
  if (match == null) {
    return text;
  }
  return match.group(1)!;
}

/// True when unit, scope, and expected dates match [original].
///
/// Reason is ignored. An unparseable scope counts as a change so validation
/// can report it.
bool activityRegisterEditFieldsUnchanged({
  required ActivityRow original,
  required String unit,
  required String scopeText,
  required String expectedStart,
  required String expectedFinish,
}) {
  if (unit.trim().toLowerCase() != original.unit.trim().toLowerCase()) {
    return false;
  }
  final double? scope = double.tryParse(scopeText.trim());
  if (scope == null || !_sameNumber(original.scope, scope)) {
    return false;
  }
  return activityRegisterApiDay(expectedStart) ==
          activityRegisterApiDay(original.expectedStart) &&
      activityRegisterApiDay(expectedFinish) ==
          activityRegisterApiDay(original.expectedFinish);
}

/// PUT `/api/activity-register/activities/{id}` body.
///
/// [confirmUnitChange] is sent true only when completed quantity is already
/// above zero, the unit changed, and the user confirmed.
ActivityEditDraft buildActivityRegisterUpdateDraft({
  required ActivityRow original,
  required String unit,
  required String scopeText,
  required String expectedStart,
  required String expectedFinish,
  required String reason,
  required bool confirmUnitChange,
}) {
  final bool unitChanged =
      unit.trim().toLowerCase() != original.unit.trim().toLowerCase();
  return ActivityEditDraft(
    unit: unit.trim(),
    scope: double.parse(scopeText.trim()),
    expectedStart: activityRegisterApiDay(expectedStart),
    expectedFinish: activityRegisterApiDay(expectedFinish),
    reason: reason.trim(),
    confirmUnitChange:
        confirmUnitChange && unitChanged && original.completed > 0,
  );
}

class ActivityRegisterValidationResult {
  const ActivityRegisterValidationResult.ok() : message = null;

  const ActivityRegisterValidationResult.error(this.message);

  final String? message;

  bool get isValid => message == null;
}

ActivityRegisterValidationResult validateActivityEdit({
  required ActivityRow original,
  required String unit,
  required String scopeText,
  required String expectedStart,
  required String expectedFinish,
  required String reason,
  required bool confirmUnitChange,
}) {
  final String trimmedReason = reason.trim();
  if (trimmedReason.isEmpty) {
    return const ActivityRegisterValidationResult.error(
      'Change reason is required',
    );
  }
  if (trimmedReason.length > activityRegisterReasonMaxLength) {
    return const ActivityRegisterValidationResult.error(
      'Change reason must be 500 characters or fewer',
    );
  }

  final String trimmedUnit = unit.trim();
  final String start = expectedStart.trim();
  final String finish = expectedFinish.trim();
  final String scopeRaw = scopeText.trim();
  if (trimmedUnit.isEmpty ||
      scopeRaw.isEmpty ||
      start.isEmpty ||
      finish.isEmpty) {
    return const ActivityRegisterValidationResult.error(
      'Unit, Current Scope, Exp. Start and Exp. Finish are required',
    );
  }

  final double? scope = double.tryParse(scopeRaw);
  if (scope == null || scope <= 0) {
    return const ActivityRegisterValidationResult.error(
      'Scope must be greater than zero',
    );
  }

  final DateTime? startDate = DateTime.tryParse(start);
  final DateTime? finishDate = DateTime.tryParse(finish);
  if (startDate == null || finishDate == null) {
    return const ActivityRegisterValidationResult.error(
      'Expected Start and Expected Finish must be valid dates',
    );
  }
  if (finishDate.isBefore(startDate)) {
    return const ActivityRegisterValidationResult.error(
      'Expected Finish cannot be earlier than Expected Start',
    );
  }

  final bool scopeChanged = !_sameNumber(original.scope, scope);
  if (scopeChanged && scope < original.completed) {
    return ActivityRegisterValidationResult.error(
      'Scope cannot be less than completed quantity '
      '(${_trimNumber(original.completed)})',
    );
  }

  final bool unitChanged =
      trimmedUnit.toLowerCase() != original.unit.trim().toLowerCase();
  if (unitChanged && original.completed > 0 && !confirmUnitChange) {
    return const ActivityRegisterValidationResult.error(
      'Please confirm the unit change',
    );
  }

  if (activityRegisterEditFieldsUnchanged(
    original: original,
    unit: trimmedUnit,
    scopeText: scopeRaw,
    expectedStart: start,
    expectedFinish: finish,
  )) {
    return const ActivityRegisterValidationResult.error(
      activityRegisterNoChangesMessage,
    );
  }

  return const ActivityRegisterValidationResult.ok();
}

ActivityRegisterValidationResult validateActivityDeleteReason(String reason) {
  final String trimmed = reason.trim();
  if (trimmed.isEmpty) {
    return const ActivityRegisterValidationResult.error(
      'Reason for deletion is required',
    );
  }
  if (trimmed.length > activityRegisterReasonMaxLength) {
    return const ActivityRegisterValidationResult.error(
      'Reason must be 500 characters or fewer',
    );
  }
  return const ActivityRegisterValidationResult.ok();
}

ActivityRegisterValidationResult validateClearActuals({
  required ActivityClearType? clearType,
  required List<String> selectedKeys,
  required String reason,
  required bool hasClearableRows,
}) {
  final String trimmed = reason.trim();
  if (trimmed.isEmpty) {
    return const ActivityRegisterValidationResult.error(
      'Reason for clearing actuals is required',
    );
  }
  if (trimmed.length > activityRegisterReasonMaxLength) {
    return const ActivityRegisterValidationResult.error(
      'Reason must be 500 characters or fewer',
    );
  }
  if (clearType == null) {
    return const ActivityRegisterValidationResult.error(
      'Please select Clear Actuals Type',
    );
  }
  if (!hasClearableRows) {
    return const ActivityRegisterValidationResult.error(
      'This activity has no actuals to clear',
    );
  }
  if (clearType == ActivityClearType.partial && selectedKeys.isEmpty) {
    return const ActivityRegisterValidationResult.error(
      'Please select at least one RFI to clear',
    );
  }
  return const ActivityRegisterValidationResult.ok();
}

bool _sameNumber(double? left, double right) {
  if (left == null) {
    return false;
  }
  return (left - right).abs() < 0.0000001;
}

String _trimNumber(num value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}

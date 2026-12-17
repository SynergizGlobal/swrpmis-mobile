import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';

enum ActivityRegisterCellEditResult { saved, missing }

const String activityRegisterEditDialogTitle =
    'Edit Activity - Modify Scope & Schedule';

const String activityRegisterEditReasonHint =
    'Enter reason for modification (e.g., design change / site constraint / scope revision)...';

/// Scope, unit, and expected dates share one update. Every row icon opens this
/// form, prefilled, and saves with PUT `/api/activity-register/activities/{id}`.
Future<ActivityRegisterCellEditResult?> showActivityRegisterCellEditSheet(
  BuildContext context, {
  required ActivityRow row,
  required List<String> units,
  required Future<void> Function(ActivityEditDraft draft) onSave,
}) {
  return showDialog<ActivityRegisterCellEditResult>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return _ActivityRegisterCellEditSheet(
        row: row,
        units: units,
        onSave: onSave,
      );
    },
  );
}

class _ActivityRegisterCellEditSheet extends StatefulWidget {
  const _ActivityRegisterCellEditSheet({
    required this.row,
    required this.units,
    required this.onSave,
  });

  final ActivityRow row;
  final List<String> units;
  final Future<void> Function(ActivityEditDraft draft) onSave;

  @override
  State<_ActivityRegisterCellEditSheet> createState() =>
      _ActivityRegisterCellEditSheetState();
}

class _ActivityRegisterCellEditSheetState
    extends State<_ActivityRegisterCellEditSheet> {
  final TextEditingController _scope = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  final DateFormat _apiDate = DateFormat('yyyy-MM-dd');
  final DateFormat _displayDate = DateFormat('dd/MM/yyyy');

  late final List<String> _units;
  late String _unit;
  DateTime? _expectedStart;
  DateTime? _expectedFinish;
  bool _confirmUnitChange = false;
  bool _saving = false;
  bool _noChanges = false;
  String? _formError;

  static const InputDecoration _fieldDecoration = InputDecoration(
    isDense: true,
    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
  );

  @override
  void initState() {
    super.initState();
    final ActivityRow row = widget.row;
    _units = <String>[];
    for (final String unit in widget.units) {
      final String text = unit.trim();
      if (text.isNotEmpty && !_units.contains(text)) {
        _units.add(text);
      }
    }
    final String current = row.unit.trim();
    if (current.isNotEmpty && !_units.contains(current)) {
      _units.insert(0, current);
    }
    _unit = current.isNotEmpty && _units.contains(current) ? current : '';
    _scope.text = activityRegisterScopeInput(row.scope);
    _expectedStart = _dateOnly(row.expectedStart);
    _expectedFinish = _dateOnly(row.expectedFinish);
  }

  @override
  void dispose() {
    _scope.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _needsUnitConfirm {
    return _unit.trim().toLowerCase() != widget.row.unit.trim().toLowerCase() &&
        widget.row.completed > 0;
  }

  void _editedField() {
    setState(() {
      _formError = null;
      _noChanges = false;
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final DateTime now = DateTime.now();
    final DateTime initial = (start ? _expectedStart : _expectedFinish) ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 15),
      lastDate: DateTime(now.year + 15, 12, 31),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      final DateTime day = DateTime(picked.year, picked.month, picked.day);
      if (start) {
        _expectedStart = day;
      } else {
        _expectedFinish = day;
      }
      _formError = null;
      _noChanges = false;
    });
  }

  String _formatApiDate(DateTime? value) {
    if (value == null) {
      return '';
    }
    return _apiDate.format(value);
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final String start = _formatApiDate(_expectedStart);
    final String finish = _formatApiDate(_expectedFinish);
    final ActivityRegisterValidationResult validation = validateActivityEdit(
      original: widget.row,
      unit: _unit,
      scopeText: _scope.text,
      expectedStart: start,
      expectedFinish: finish,
      reason: _reason.text,
      confirmUnitChange: _confirmUnitChange,
    );
    if (!validation.isValid) {
      setState(() {
        _noChanges = validation.message == activityRegisterNoChangesMessage;
        _formError = _noChanges ? null : validation.message;
      });
      return;
    }
    setState(() {
      _saving = true;
      _noChanges = false;
      _formError = null;
    });
    try {
      await widget.onSave(
        buildActivityRegisterUpdateDraft(
          original: widget.row,
          unit: _unit,
          scopeText: _scope.text,
          expectedStart: start,
          expectedFinish: finish,
          reason: _reason.text,
          confirmUnitChange: _confirmUnitChange,
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(ActivityRegisterCellEditResult.saved);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Unable to save',
        message: activityRegisterDialogMessage(error),
      );
      final bool missing =
          error is DioException && error.response?.statusCode == 404;
      if (missing && mounted) {
        Navigator.of(context).pop(ActivityRegisterCellEditResult.missing);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Stack(
            children: <Widget>[
              SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _header(theme),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      child: _form(theme),
                    ),
                  ],
                ),
              ),
              if (_saving)
                const Positioned.fill(child: AppFullscreenLoader.blocking()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final Color bar =
        theme.appBarTheme.backgroundColor ?? AppTheme.brandPrimary;
    return Material(
      color: bar,
      child: Row(
        children: <Widget>[
          const SizedBox(width: 12),
          const Icon(Icons.edit_outlined, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                activityRegisterEditDialogTitle,
                maxLines: 2,
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 15,
                  height: 1.2,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            visualDensity: VisualDensity.compact,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _form(ThemeData theme) {
    final bool dark = theme.brightness == Brightness.dark;
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _summary(theme),
        if (_noChanges) ...<Widget>[
          const SizedBox(height: 8),
          _noChangesBanner(theme),
        ],
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: _unitColumn(theme, required)),
            const SizedBox(width: 8),
            Expanded(child: _scopeColumn(theme, required)),
          ],
        ),
        if (_needsUnitConfirm) ...<Widget>[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            visualDensity: VisualDensity.compact,
            value: _confirmUnitChange,
            onChanged: _saving
                ? null
                : (bool? value) {
                    setState(() {
                      _confirmUnitChange = value ?? false;
                      _formError = null;
                      _noChanges = false;
                    });
                  },
            title: const Text(
              'Changing the unit will not convert existing quantities.',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _dateColumn(
                theme: theme,
                requiredColor: required,
                label: 'Exp. Start',
                value: _expectedStart,
                onTap: () => _pickDate(start: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _dateColumn(
                theme: theme,
                requiredColor: required,
                label: 'Exp. Finish',
                value: _expectedFinish,
                onTap: () => _pickDate(start: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _label(theme, 'Change Reason', required),
        const SizedBox(height: 4),
        TextField(
          key: const Key('activity-register-reason'),
          controller: _reason,
          enabled: !_saving,
          minLines: 3,
          maxLines: 5,
          maxLength: activityRegisterReasonMaxLength,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _formError = null),
          decoration: const InputDecoration(
            isDense: true,
            counterText: '',
            hintText: activityRegisterEditReasonHint,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
        ),
        if (_formError != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            _formError!,
            style: theme.textTheme.bodySmall?.copyWith(color: required),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 40),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 40),
                ),
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _noChangesBanner(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        activityRegisterNoChangesMessage,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onErrorContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _summary(ThemeData theme) {
    final bool dark = theme.brightness == Brightness.dark;
    final TextStyle? base = theme.textTheme.bodySmall?.copyWith(height: 1.35);
    final TextStyle bold = (base ?? const TextStyle()).copyWith(
      fontWeight: FontWeight.w800,
    );
    final ActivityRow row = widget.row;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: dark ? 0.22 : 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text.rich(
        TextSpan(
          style: base,
          children: <InlineSpan>[
            TextSpan(text: 'Task Code: ', style: bold),
            TextSpan(text: _blank(row.taskCode)),
            const TextSpan(text: '   '),
            TextSpan(text: 'Activity: ', style: bold),
            TextSpan(text: _blank(row.activityName)),
            const TextSpan(text: '   '),
            TextSpan(text: 'Component: ', style: bold),
            TextSpan(text: _componentLabel(row)),
          ],
        ),
      ),
    );
  }

  Widget _unitColumn(ThemeData theme, Color required) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _label(theme, 'Unit', required),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: ValueKey<String>('unit-$_unit-${_units.length}'),
          initialValue: _unit,
          isExpanded: true,
          isDense: true,
          items: <DropdownMenuItem<String>>[
            DropdownMenuItem<String>(value: '', child: _menuItem('', 'Select')),
            for (final String unit in _units)
              DropdownMenuItem<String>(
                value: unit,
                child: _menuItem(unit, unit),
              ),
          ],
          selectedItemBuilder: (BuildContext context) {
            return <Widget>[
              const _SelectedUnit('Select'),
              for (final String unit in _units) _SelectedUnit(unit),
            ];
          },
          onChanged: _saving
              ? null
              : (String? value) {
                  setState(() {
                    _unit = value ?? '';
                    if (!_needsUnitConfirm) {
                      _confirmUnitChange = false;
                    }
                    _formError = null;
                    _noChanges = false;
                  });
                },
          decoration: _fieldDecoration,
        ),
      ],
    );
  }

  Widget _menuItem(String value, String label) {
    final bool selected = _unit == value;
    final Color color = Theme.of(context).colorScheme.primary;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 18,
          child: selected ? Icon(Icons.check, size: 16, color: color) : null,
        ),
        const SizedBox(width: 4),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _scopeColumn(ThemeData theme, Color required) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _label(theme, 'Current Scope', required),
        const SizedBox(height: 4),
        TextField(
          key: const Key('activity-register-scope'),
          controller: _scope,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => _editedField(),
          decoration: _fieldDecoration,
        ),
      ],
    );
  }

  Widget _dateColumn({
    required ThemeData theme,
    required Color requiredColor,
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    final String text = value == null ? 'Select' : _displayDate.format(value);
    final AppPalette palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _label(theme, label, requiredColor),
        const SizedBox(height: 4),
        InkWell(
          onTap: _saving ? null : onTap,
          child: InputDecorator(
            decoration: _fieldDecoration.copyWith(
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),
            ),
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: value == null ? palette.mutedText : null,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(ThemeData theme, String text, Color required) {
    return Text.rich(
      TextSpan(
        text: '$text ',
        children: <InlineSpan>[
          TextSpan(
            text: '*',
            style: TextStyle(color: required),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _SelectedUnit extends StatelessWidget {
  const _SelectedUnit(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(label, overflow: TextOverflow.ellipsis),
    );
  }
}

String _blank(String value) {
  final String text = value.trim();
  return text.isEmpty ? '—' : text;
}

String _componentLabel(ActivityRow row) {
  final String name = row.component.trim();
  final String id = row.componentId.trim();
  if (name.isEmpty && id.isEmpty) {
    return '—';
  }
  if (id.isEmpty) {
    return name;
  }
  if (name.isEmpty) {
    return id;
  }
  return '$name ($id)';
}

DateTime? _dateOnly(String raw) {
  final String day = activityRegisterApiDay(raw);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
    return null;
  }
  final int? year = int.tryParse(day.substring(0, 4));
  final int? month = int.tryParse(day.substring(5, 7));
  final int? date = int.tryParse(day.substring(8, 10));
  if (year == null || month == null || date == null) {
    return null;
  }
  if (month < 1 || month > 12 || date < 1 || date > 31) {
    return null;
  }
  return DateTime(year, month, date);
}

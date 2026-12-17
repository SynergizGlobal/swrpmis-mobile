import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class ActivityRegisterEditPage extends ConsumerStatefulWidget {
  const ActivityRegisterEditPage({
    super.key,
    required this.activityId,
    this.initial,
  });

  static const String routeName = 'forms-activity-register-edit';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId/edit';
  }

  final int activityId;
  final ActivityRow? initial;

  @override
  ConsumerState<ActivityRegisterEditPage> createState() =>
      _ActivityRegisterEditPageState();
}

class _ActivityRegisterEditPageState
    extends ConsumerState<ActivityRegisterEditPage> {
  final TextEditingController _scope = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  final DateFormat _apiDate = DateFormat('yyyy-MM-dd');

  ActivityRow? _original;
  List<String> _units = const <String>[];
  String? _unit;
  DateTime? _expectedStart;
  DateTime? _expectedFinish;
  bool _confirmUnitChange = false;
  bool _loading = true;
  bool _saving = false;
  Object? _error;
  String? _formError;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _scope.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ActivityRegisterRemoteDataSource source = ref.read(
        activityRegisterRemoteDataSourceProvider,
      );
      final ActivityRow activity =
          widget.initial ?? await source.fetchActivity(widget.activityId);
      final List<String> units = await source.fetchUnits();
      if (!mounted) {
        return;
      }
      final List<String> unitOptions = <String>[...units];
      if (activity.unit.isNotEmpty && !unitOptions.contains(activity.unit)) {
        unitOptions.insert(0, activity.unit);
      }
      setState(() {
        _original = activity;
        _units = unitOptions;
        _unit = activity.unit.isEmpty ? null : activity.unit;
        _scope.text = activityRegisterScopeInput(activity.scope);
        _expectedStart = DateTime.tryParse(activity.expectedStart);
        _expectedFinish = DateTime.tryParse(activity.expectedFinish);
        _confirmUnitChange = false;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  bool get _unitChanged {
    final ActivityRow? original = _original;
    if (original == null) {
      return false;
    }
    return (_unit ?? '').trim().toLowerCase() !=
        original.unit.trim().toLowerCase();
  }

  bool get _needsUnitConfirm => _unitChanged && (_original?.completed ?? 0) > 0;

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
      if (start) {
        _expectedStart = picked;
      } else {
        _expectedFinish = picked;
      }
      _formError = null;
    });
  }

  Future<void> _save() async {
    final ActivityRow? original = _original;
    if (original == null || _saving) {
      return;
    }
    final ActivityRegisterValidationResult validation = validateActivityEdit(
      original: original,
      unit: _unit ?? '',
      scopeText: _scope.text,
      expectedStart: _expectedStart == null
          ? ''
          : _apiDate.format(_expectedStart!),
      expectedFinish: _expectedFinish == null
          ? ''
          : _apiDate.format(_expectedFinish!),
      reason: _reason.text,
      confirmUnitChange: _confirmUnitChange,
    );
    if (!validation.isValid) {
      setState(() => _formError = validation.message);
      return;
    }
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await ref
          .read(activityRegisterRemoteDataSourceProvider)
          .updateActivity(
            activityId: original.activityId,
            draft: buildActivityRegisterUpdateDraft(
              original: original,
              unit: _unit ?? '',
              scopeText: _scope.text,
              expectedStart: _apiDate.format(_expectedStart!),
              expectedFinish: _apiDate.format(_expectedFinish!),
              reason: _reason.text,
              confirmUnitChange: _confirmUnitChange,
            ),
          );
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Saved',
        message: 'Activity updated successfully.',
      );
      if (mounted) {
        context.pop(true);
      }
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final ActivityRow? original = _original;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          original == null || original.taskCode.isEmpty
              ? 'Edit Activity'
              : 'Edit ${original.taskCode}',
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: _loading || _saving),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _error is DioException
                    ? userFriendlyErrorMessage(_error! as DioException)
                    : _error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final ActivityRow? original = _original;
    if (original == null) {
      return const SizedBox.shrink();
    }
    final AppPalette palette = AppPalette.of(context);
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        Text(
          'Completed: ${original.completed}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: palette.mutedText,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: 'Unit ',
            children: <InlineSpan>[
              TextSpan(
                text: '*',
                style: TextStyle(color: required),
              ),
            ],
          ),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey<String>('unit-${_unit ?? 'none'}-${_units.length}'),
          initialValue: _unit,
          items: <DropdownMenuItem<String>>[
            for (final String unit in _units)
              DropdownMenuItem<String>(value: unit, child: Text(unit)),
          ],
          onChanged: _saving
              ? null
              : (String? value) {
                  setState(() {
                    _unit = value;
                    if (!_needsUnitConfirm) {
                      _confirmUnitChange = false;
                    }
                    _formError = null;
                  });
                },
          decoration: const InputDecoration(isDense: true),
        ),
        if (_needsUnitConfirm) ...<Widget>[
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: _confirmUnitChange,
            onChanged: _saving
                ? null
                : (bool? value) {
                    setState(() {
                      _confirmUnitChange = value ?? false;
                      _formError = null;
                    });
                  },
            title: const Text(
              'Changing the unit will not convert existing quantities.',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: 'Current Scope ',
            children: <InlineSpan>[
              TextSpan(
                text: '*',
                style: TextStyle(color: required),
              ),
            ],
          ),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _scope,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() => _formError = null),
          decoration: const InputDecoration(isDense: true),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _DateField(
                label: 'Exp. Start',
                requiredMark: true,
                value: _expectedStart,
                enabled: !_saving,
                onTap: () => _pickDate(start: true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DateField(
                label: 'Exp. Finish',
                requiredMark: true,
                value: _expectedFinish,
                enabled: !_saving,
                onTap: () => _pickDate(start: false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: 'Change reason ',
            children: <InlineSpan>[
              TextSpan(
                text: '*',
                style: TextStyle(color: required),
              ),
            ],
          ),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _reason,
          enabled: !_saving,
          minLines: 3,
          maxLines: 5,
          maxLength: activityRegisterReasonMaxLength,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _formError = null),
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'Why is this activity being changed?',
          ),
        ),
        if (_formError != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            _formError!,
            style: theme.textTheme.bodySmall?.copyWith(color: required),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const AppButtonLoader.white(height: 18)
              : const Text('Save'),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    required this.enabled,
    this.requiredMark = false,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final bool enabled;
  final bool requiredMark;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;
    final String text = value == null
        ? 'Select'
        : DateFormat('dd/MM/yyyy').format(value!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text.rich(
          TextSpan(
            text: '$label ',
            children: <InlineSpan>[
              if (requiredMark)
                TextSpan(
                  text: '*',
                  style: TextStyle(color: required),
                ),
            ],
          ),
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: enabled ? onTap : null,
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size.fromHeight(44),
          ),
          child: Text(text),
        ),
      ],
    );
  }
}

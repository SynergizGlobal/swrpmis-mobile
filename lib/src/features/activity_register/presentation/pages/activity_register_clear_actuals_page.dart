import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class ActivityRegisterClearActualsPage extends ConsumerStatefulWidget {
  const ActivityRegisterClearActualsPage({super.key, required this.activityId});

  static const String routeName = 'forms-activity-register-clear-actuals';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId/clear-actuals';
  }

  final int activityId;

  @override
  ConsumerState<ActivityRegisterClearActualsPage> createState() =>
      _ActivityRegisterClearActualsPageState();
}

class _ActivityRegisterClearActualsPageState
    extends ConsumerState<ActivityRegisterClearActualsPage> {
  final TextEditingController _reason = TextEditingController();

  ActivityRow? _activity;
  List<ActivityClearableRfi> _rows = const <ActivityClearableRfi>[];
  final Set<String> _selected = <String>{};
  ActivityClearType? _clearType;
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
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchActivity(widget.activityId),
        source.fetchClearableRfis(widget.activityId),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _activity = results[0] as ActivityRow;
        _rows = results[1] as List<ActivityClearableRfi>;
        _selected.clear();
        _clearType = null;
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

  bool _isSelected(ActivityClearableRfi row) {
    if (_clearType == ActivityClearType.full) {
      return true;
    }
    return _selected.contains(row.key);
  }

  double get _currentActuals => _activity?.completed ?? 0;

  double get _clearingActuals {
    double total = 0;
    for (final ActivityClearableRfi row in _rows) {
      if (_isSelected(row)) {
        total += row.quantity;
      }
    }
    return total;
  }

  double get _afterActuals {
    final double value = _currentActuals - _clearingActuals;
    return value < 0 ? 0 : value;
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final ActivityRegisterValidationResult validation = validateClearActuals(
      clearType: _clearType,
      selectedKeys: _selected.toList(growable: false),
      reason: _reason.text,
      hasClearableRows: _rows.isNotEmpty,
    );
    if (!validation.isValid) {
      setState(() => _formError = validation.message);
      return;
    }

    final bool confirmed = await AppDialog.confirm(
      context,
      destructive: true,
      title: 'Confirm Clear Actuals',
      message:
          'Linked RFIs may be rejected. This cannot be undone from the app. Continue?',
      primaryLabel: 'Clear Actuals',
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final String message = await ref
          .read(activityRegisterRemoteDataSourceProvider)
          .clearActuals(
            activityId: widget.activityId,
            clearType: _clearType!,
            keys: _selected.toList(growable: false),
            reason: _reason.text.trim(),
          );
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Actuals cleared',
        message: message,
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
        title: 'Unable to clear actuals',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ActivityRow? activity = _activity;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          activity == null || activity.taskCode.isEmpty
              ? 'Clear Actuals'
              : 'Clear ${activity.taskCode}',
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
    if (_activity == null) {
      return const SizedBox.shrink();
    }

    final ThemeData theme = Theme.of(context);
    final AppPalette palette = AppPalette.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        _TotalsCard(
          current: _currentActuals,
          clearing: _clearingActuals,
          after: _afterActuals,
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: 'Clear Actuals Type ',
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
        const SizedBox(height: 4),
        IgnorePointer(
          ignoring: _saving,
          child: Opacity(
            opacity: _saving ? 0.55 : 1,
            child: RadioGroup<ActivityClearType>(
              groupValue: _clearType,
              onChanged: (ActivityClearType? value) {
                setState(() {
                  _clearType = value;
                  if (value == ActivityClearType.full) {
                    _selected.clear();
                  }
                  _formError = null;
                });
              },
              child: const Column(
                children: <Widget>[
                  RadioListTile<ActivityClearType>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Partial'),
                    value: ActivityClearType.partial,
                  ),
                  RadioListTile<ActivityClearType>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Full'),
                    value: ActivityClearType.full,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Clearable RFIs',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        if (_rows.isEmpty)
          Text(
            'This activity has no actuals to clear.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedText,
            ),
          )
        else
          for (final ActivityClearableRfi row in _rows)
            _ClearableRow(
              row: row,
              selected: _isSelected(row),
              selectable: _clearType == ActivityClearType.partial && !_saving,
              onChanged: (bool? checked) {
                setState(() {
                  if (checked == true) {
                    _selected.add(row.key);
                  } else {
                    _selected.remove(row.key);
                  }
                  _formError = null;
                });
              },
            ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: 'Reason ',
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
            hintText: 'Reason for clearing actuals',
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
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.railwayRed,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const AppButtonLoader.white(height: 18)
              : const Text('Clear Actuals'),
        ),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({
    required this.current,
    required this.clearing,
    required this.after,
  });

  final double current;
  final double clearing;
  final double after;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Expanded(child: _total(context, 'Current actuals', current)),
            Expanded(child: _total(context, 'To be cleared', clearing)),
            Expanded(child: _total(context, 'After clearing', after)),
          ],
        ),
      ),
    );
  }

  Widget _total(BuildContext context, String label, double value) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      children: <Widget>[
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: palette.mutedText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          activityRegisterQuantityLabel(value),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _ClearableRow extends StatelessWidget {
  const _ClearableRow({
    required this.row,
    required this.selected,
    required this.selectable,
    required this.onChanged,
  });

  final ActivityClearableRfi row;
  final bool selected;
  final bool selectable;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String fate = activityRegisterClearFateLabel(
      selected: selected,
      source: row.source,
      otherActivities: row.otherActivities,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.fieldFill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.borderSubtle),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (selectable)
                    Checkbox(value: selected, onChanged: onChanged)
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 8, 0),
                      child: Icon(
                        selected
                            ? Icons.check_circle_outline_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: palette.mutedText,
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            row.displayName,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Qty ${activityRegisterQuantityLabel(row.quantity)} · '
                            '${activityRegisterRfiStatusLabel(row.status)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.mutedText),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.cardSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.borderSubtle),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          fate,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

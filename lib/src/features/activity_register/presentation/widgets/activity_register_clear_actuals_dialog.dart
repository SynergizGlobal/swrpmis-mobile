import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_dialog_widgets.dart';

const String activityRegisterClearActualsTitle =
    'Clear Actuals - Reset Activity Progress';

const String activityRegisterClearActualsInfo =
    'You can clear actuals for specific RFIs (partial) or for all RFIs (full) '
    'linked to this activity. The selected RFI actuals will be rejected and '
    'their quantities will be removed from the activity progress.';

class ActivityRegisterClearActualsRequest {
  const ActivityRegisterClearActualsRequest({
    required this.clearType,
    required this.keys,
    required this.reason,
  });

  final ActivityClearType clearType;
  final List<String> keys;
  final String reason;
}

Future<ActivityRegisterClearActualsRequest?>
showActivityRegisterClearActualsDialog(
  BuildContext context, {
  required ActivityRow activity,
  required List<ActivityClearableRfi> rfis,
}) {
  return showDialog<ActivityRegisterClearActualsRequest>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return ActivityRegisterClearActualsDialog(activity: activity, rfis: rfis);
    },
  );
}

class ActivityRegisterClearActualsDialog extends StatefulWidget {
  const ActivityRegisterClearActualsDialog({
    super.key,
    required this.activity,
    required this.rfis,
  });

  final ActivityRow activity;
  final List<ActivityClearableRfi> rfis;

  @override
  State<ActivityRegisterClearActualsDialog> createState() =>
      _ActivityRegisterClearActualsDialogState();
}

class _ActivityRegisterClearActualsDialogState
    extends State<ActivityRegisterClearActualsDialog> {
  final TextEditingController _reason = TextEditingController();
  final Set<String> _selected = <String>{};
  ActivityClearType _clearType = ActivityClearType.partial;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool _isSelected(ActivityClearableRfi row) {
    if (_clearType == ActivityClearType.full) {
      return true;
    }
    return _selected.contains(row.key);
  }

  bool get _allPartialSelected {
    if (widget.rfis.isEmpty) {
      return false;
    }
    for (final ActivityClearableRfi row in widget.rfis) {
      if (!_selected.contains(row.key)) {
        return false;
      }
    }
    return true;
  }

  void _toggleAllPartial(bool? checked) {
    setState(() {
      _selected.clear();
      if (checked == true) {
        for (final ActivityClearableRfi row in widget.rfis) {
          _selected.add(row.key);
        }
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    final ActivityRegisterValidationResult validation = validateClearActuals(
      clearType: _clearType,
      selectedKeys: _selected.toList(growable: false),
      reason: _reason.text,
      hasClearableRows: widget.rfis.isNotEmpty,
    );
    if (!validation.isValid) {
      setState(() => _error = validation.message);
      return;
    }

    final int selectedCount = _clearType == ActivityClearType.full
        ? widget.rfis.length
        : _selected.length;
    final bool confirmed = await AppDialog.confirm(
      context,
      destructive: true,
      title: 'Confirm Clear Actuals',
      message: activityRegisterClearActualsConfirmMessage(
        clearType: _clearType,
        selectedCount: selectedCount,
      ),
      primaryLabel: 'OK',
    );
    if (!confirmed || !mounted) {
      return;
    }

    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      ActivityRegisterClearActualsRequest(
        clearType: _clearType,
        keys: _selected.toList(growable: false),
        reason: _reason.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final AppPalette palette = AppPalette.of(context);
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;
    final Color infoFill = dark
        ? const Color(0xFF3A2A10)
        : const Color(0xFFFFF8E8);
    final Color infoBorder = dark
        ? const Color(0xFF8A6A2A)
        : const Color(0xFFF3D48A);
    final Color infoIcon = dark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);
    final ActivityRow activity = widget.activity;
    final String unit = activity.unit.trim();
    final String qtyHeader = unit.isEmpty ? 'Qty' : 'Qty ($unit)';
    final bool partial = _clearType == ActivityClearType.partial;
    final String actionLabel = partial
        ? 'Clear Selected Actuals & Reject RFIs'
        : 'Clear All Actuals & Reject RFIs';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double maxWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 980;
          final double maxHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 740;
          return SizedBox(
            width: maxWidth > 980 ? 980 : maxWidth,
            height: maxHeight > 740 ? 740 : maxHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ActivityRegisterDialogHeader(
                  icon: Icons.restart_alt_rounded,
                  title: activityRegisterClearActualsTitle,
                  onClose: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    primary: false,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: infoFill,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: infoBorder),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: infoIcon,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    activityRegisterClearActualsInfo,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: dark ? 0.28 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            child: Text.rich(
                              TextSpan(
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.4,
                                ),
                                children: <InlineSpan>[
                                  const TextSpan(
                                    text: 'Task Code: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: activityRegisterShownText(
                                      activity.taskCode,
                                    ),
                                  ),
                                  const TextSpan(text: '    '),
                                  const TextSpan(
                                    text: 'Activity: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: activityRegisterShownText(
                                      activity.activityName,
                                    ),
                                  ),
                                  const TextSpan(text: '\n'),
                                  const TextSpan(
                                    text: 'Component: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: activityRegisterComponentSummary(
                                      component: activity.component,
                                      componentId: activity.componentId,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
                            color: palette.mutedText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        RadioGroup<ActivityClearType>(
                          groupValue: _clearType,
                          onChanged: (ActivityClearType? value) {
                            if (value == null) {
                              return;
                            }
                            setState(() {
                              _clearType = value;
                              if (value == ActivityClearType.full) {
                                _selected.clear();
                              }
                              _error = null;
                            });
                          },
                          child: const Row(
                            children: <Widget>[
                              Expanded(
                                child: RadioListTile<ActivityClearType>(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                  title: Text(
                                    'Partial (Selected RFIs)',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  value: ActivityClearType.partial,
                                ),
                              ),
                              Expanded(
                                child: RadioListTile<ActivityClearType>(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                  title: Text(
                                    'Full (All RFIs)',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  value: ActivityClearType.full,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text.rich(
                          TextSpan(
                            text: 'Reason for Clearing Actuals ',
                            children: <InlineSpan>[
                              TextSpan(
                                text: '*',
                                style: TextStyle(color: required),
                              ),
                            ],
                          ),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: palette.mutedText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          key: const Key(
                            'activity-register-clear-actuals-reason',
                          ),
                          controller: _reason,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: activityRegisterReasonMaxLength,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) {
                            if (_error != null) {
                              setState(() => _error = null);
                            }
                          },
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText:
                                'Enter reason for clearing actuals (e.g., measurement error in the selected RFIs)...',
                            counterText: '',
                          ),
                        ),
                        if (_error != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            _error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: required,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'Linked RFI Records (${widget.rfis.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (widget.rfis.isEmpty)
                          Text(
                            'This activity has no actuals to clear.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedText,
                            ),
                          )
                        else
                          ActivityRegisterGrid(
                            columnWidths: const <double>[
                              44,
                              52,
                              140,
                              200,
                              110,
                              110,
                              110,
                              110,
                              96,
                              120,
                              120,
                            ],
                            headers: <String>[
                              '',
                              'S. No.',
                              'Task Code',
                              'RFI ID',
                              'Inspection Date',
                              'Closed Date',
                              'Inspected By',
                              'Closed By',
                              qtyHeader,
                              'Remarks',
                              'Action After Clearing',
                            ],
                            headerCells: <Widget>[
                              Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: partial ? _allPartialSelected : true,
                                    onChanged: partial
                                        ? _toggleAllPartial
                                        : null,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                    side: const BorderSide(
                                      color: Colors.white70,
                                    ),
                                    fillColor: WidgetStateProperty.resolveWith((
                                      Set<WidgetState> states,
                                    ) {
                                      if (states.contains(
                                        WidgetState.disabled,
                                      )) {
                                        return Colors.white24;
                                      }
                                      if (states.contains(
                                        WidgetState.selected,
                                      )) {
                                        return Colors.white;
                                      }
                                      return Colors.transparent;
                                    }),
                                    checkColor: AppTheme.dataTableHeaderFill,
                                  ),
                                ),
                              ),
                              for (final String header in <String>[
                                'S. No.',
                                'Task Code',
                                'RFI ID',
                                'Inspection Date',
                                'Closed Date',
                                'Inspected By',
                                'Closed By',
                                qtyHeader,
                                'Remarks',
                                'Action After Clearing',
                              ])
                                Text(
                                  header,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                            ],
                            rows: <List<Widget>>[
                              for (
                                int index = 0;
                                index < widget.rfis.length;
                                index++
                              )
                                _rfiRow(
                                  context,
                                  serial: index + 1,
                                  row: widget.rfis[index],
                                  selected: _isSelected(widget.rfis[index]),
                                  selectable: partial,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          key: const Key(
                            'activity-register-clear-actuals-confirm',
                          ),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            backgroundColor: AppTheme.railwayRed,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _submit,
                          child: Text(
                            actionLabel,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _rfiRow(
    BuildContext context, {
    required int serial,
    required ActivityClearableRfi row,
    required bool selected,
    required bool selectable,
  }) {
    final String fate = activityRegisterClearFateLabel(selected: selected);
    return <Widget>[
      Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: selected,
            onChanged: selectable
                ? (bool? checked) {
                    setState(() {
                      if (checked == true) {
                        _selected.add(row.key);
                      } else {
                        _selected.remove(row.key);
                      }
                      _error = null;
                    });
                  }
                : null,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
      ),
      activityRegisterGridText(context, '$serial', align: TextAlign.center),
      activityRegisterGridText(
        context,
        activityRegisterShownText(widget.activity.taskCode),
      ),
      activityRegisterGridText(context, row.displayName),
      activityRegisterGridText(
        context,
        activityRegisterShownDate(row.inspectionDate),
        align: TextAlign.center,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownDate(row.closedDate),
        align: TextAlign.center,
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(row.inspectedBy),
      ),
      activityRegisterGridText(
        context,
        activityRegisterShownText(row.closedBy),
      ),
      activityRegisterGridText(
        context,
        activityRegisterGroupedQuantity(row.quantity),
        align: TextAlign.center,
      ),
      activityRegisterGridText(context, activityRegisterShownText(row.remarks)),
      Center(
        child: _ActionPill(label: fate, clear: selected),
      ),
    ];
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({required this.label, required this.clear});

  final String label;
  final bool clear;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color fill = clear
        ? (dark ? const Color(0xFF7F1D1D) : const Color(0xFFFEE2E2))
        : (dark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7));
    final Color foreground = clear
        ? (dark ? const Color(0xFFFECACA) : const Color(0xFFB91C1C))
        : (dark ? const Color(0xFFBBF7D0) : const Color(0xFF15803D));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: foreground,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

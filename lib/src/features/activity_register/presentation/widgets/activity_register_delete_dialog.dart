import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_validation.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_dialog_widgets.dart';

Future<String?> showActivityRegisterDeleteDialog(
  BuildContext context, {
  required ActivityRow activity,
  required Future<String> Function(String reason) onDelete,
}) {
  return showDialog<String>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return _ActivityRegisterDeleteDialog(
        activity: activity,
        onDelete: onDelete,
      );
    },
  );
}

class _ActivityRegisterDeleteDialog extends StatefulWidget {
  const _ActivityRegisterDeleteDialog({
    required this.activity,
    required this.onDelete,
  });

  final ActivityRow activity;
  final Future<String> Function(String reason) onDelete;

  @override
  State<_ActivityRegisterDeleteDialog> createState() =>
      _ActivityRegisterDeleteDialogState();
}

class _ActivityRegisterDeleteDialogState
    extends State<_ActivityRegisterDeleteDialog> {
  final TextEditingController _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) {
      return;
    }
    final ActivityRegisterValidationResult validation =
        validateActivityDeleteReason(_reason.text);
    if (!validation.isValid) {
      setState(() => _error = validation.message);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final String message = await widget.onDelete(_reason.text.trim());
      if (mounted) {
        Navigator.of(context).pop(message);
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _error = error is DioException
            ? activityRegisterDialogMessage(error)
            : 'Unable to delete this activity. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final AppPalette palette = AppPalette.of(context);
    final Color required = dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed;
    final ActivityRow activity = widget.activity;
    final Color warningFill = dark
        ? const Color(0xFF3A2A10)
        : const Color(0xFFFFF8E8);
    final Color warningBorder = dark
        ? const Color(0xFF8A6A2A)
        : const Color(0xFFF3D48A);
    final Color warningIcon = dark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ActivityRegisterDialogHeader(
                  icon: Icons.delete_outline_rounded,
                  title: 'Delete Activity',
                  onClose: _busy ? null : () => Navigator.of(context).pop(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: warningFill,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: warningBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.warning_amber_rounded,
                                color: warningIcon,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Are you sure you want to delete this activity?',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            height: 1.3,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'This will remove the activity from active Execution & Monitoring. The record is kept for audit.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(height: 1.35),
                                    ),
                                  ],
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
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                TextSpan(
                                  text: activityRegisterShownText(
                                    activity.taskCode,
                                  ),
                                ),
                                const TextSpan(text: '    '),
                                const TextSpan(
                                  text: 'Activity: ',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                TextSpan(
                                  text: activityRegisterShownText(
                                    activity.activityName,
                                  ),
                                ),
                                const TextSpan(text: '\n'),
                                const TextSpan(
                                  text: 'Component: ',
                                  style: TextStyle(fontWeight: FontWeight.w800),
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
                          text: 'Reason for Deletion ',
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
                        key: const Key('activity-register-delete-reason'),
                        controller: _reason,
                        enabled: !_busy,
                        autofocus: true,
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
                          hintText: 'Enter reason for deletion...',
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
                      const Divider(height: 1),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                foregroundColor: theme.colorScheme.onSurface,
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              key: const Key(
                                'activity-register-delete-confirm',
                              ),
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                backgroundColor: AppTheme.railwayRed,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppTheme.railwayRed
                                    .withValues(alpha: 0.6),
                              ),
                              onPressed: _busy ? null : _confirm,
                              child: _busy
                                  ? const AppButtonLoader.white(height: 18)
                                  : const Text('Delete Activity'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

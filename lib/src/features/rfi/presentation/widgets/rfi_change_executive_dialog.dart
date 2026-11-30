import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_assign_person_option.dart';

/// Opens the web-style **Select Person to Assign** dialog.
///
/// Returns `true` when assign succeeded.
Future<bool> showRfiChangeExecutiveDialog(
  BuildContext context, {
  required String rfiId,
  required String contractId,
  required String rfiCategory,
}) async {
  final bool? assigned = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) => _RfiChangeExecutiveDialog(
      rfiId: rfiId,
      contractId: contractId,
      rfiCategory: rfiCategory,
    ),
  );
  return assigned == true;
}

class _RfiChangeExecutiveDialog extends ConsumerStatefulWidget {
  const _RfiChangeExecutiveDialog({
    required this.rfiId,
    required this.contractId,
    required this.rfiCategory,
  });

  final String rfiId;
  final String contractId;
  final String rfiCategory;

  @override
  ConsumerState<_RfiChangeExecutiveDialog> createState() =>
      _RfiChangeExecutiveDialogState();
}

class _RfiChangeExecutiveDialogState
    extends ConsumerState<_RfiChangeExecutiveDialog> {
  List<RfiAssignPersonOption> _people = const <RfiAssignPersonOption>[];
  RfiAssignPersonOption? _selected;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _selected = null;
    });
    try {
      final List<RfiAssignPersonOption> people = await ref
          .read(rfiRemoteDataSourceProvider)
          .fetchEngineerNames(
            rfiCategory: widget.rfiCategory,
            contractId: widget.contractId,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _people = people;
        _loading = false;
        if (people.isEmpty) {
          _error = 'No people available to assign for this contract.';
        }
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString();
      });
    }
  }

  Future<void> _done() async {
    final RfiAssignPersonOption? selected = _selected;
    if (selected == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final String message = await ref
          .read(rfiRemoteDataSourceProvider)
          .assignClientPerson(
            rfiId: widget.rfiId,
            clientUserId: selected.userId,
            assignedPersonClient: selected.username,
            clientDepartment: selected.department,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Change Executive',
        message: message,
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Change Executive',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool canDone =
        _selected != null && !_busy && !_loading && _error == null;

    return AlertDialog(
      titlePadding: EdgeInsets.zero,
      title: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.cardRadius),
          ),
        ),
        child: Text(
          'Select Person to Assign',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: scheme.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      content: SizedBox(
        width: 360,
        child: _loading
            ? const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_error != null) ...<Widget>[
                    Text(
                      _error!,
                      style: TextStyle(color: scheme.error),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _busy ? null : _load,
                        child: const Text('Retry'),
                      ),
                    ),
                  ] else
                    DropdownButtonFormField<RfiAssignPersonOption>(
                      initialValue: _selected,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      hint: const Text('Select person'),
                      items: <DropdownMenuItem<RfiAssignPersonOption>>[
                        for (final RfiAssignPersonOption option in _people)
                          DropdownMenuItem<RfiAssignPersonOption>(
                            value: option,
                            child: Text(
                              option.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (RfiAssignPersonOption? value) {
                              setState(() => _selected = value);
                            },
                    ),
                ],
              ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppTheme.fieldHeight),
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                ),
                onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, AppTheme.fieldHeight),
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                ),
                onPressed: canDone ? _done : null,
                child: _busy
                    ? const AppButtonLoader.white(height: 18)
                    : const Text('Done'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

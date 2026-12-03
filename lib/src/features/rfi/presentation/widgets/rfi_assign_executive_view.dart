import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_assign_executive.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_assign_executive_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_assign_executive_table.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class RfiAssignExecutiveView extends ConsumerWidget {
  const RfiAssignExecutiveView({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(rfiAssignFormControllerProvider);
    ref.watch(rfiAssignLogControllerProvider);
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                'Assign Executive',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          TabBar(
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: AppPalette.of(context).mutedText,
            indicatorColor: Theme.of(context).colorScheme.primary,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            tabs: const <Widget>[
              Tab(text: 'Assign'),
              Tab(text: 'Log'),
            ],
          ),
          const Expanded(
            child: TabBarView(children: <Widget>[_AssignTab(), _LogTab()]),
          ),
        ],
      ),
    );
  }
}

class _AssignTab extends ConsumerStatefulWidget {
  const _AssignTab();

  @override
  ConsumerState<_AssignTab> createState() => _AssignTabState();
}

class _AssignTabState extends ConsumerState<_AssignTab> {
  Future<void> _submit(RfiAssignFormController controller) async {
    final String? validation = controller.validateSubmit();
    if (validation != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Cannot submit',
        message: validation,
      );
      return;
    }
    try {
      final String message = await controller.submit();
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Assigned',
        message: message,
      );
      if (!mounted) {
        return;
      }
      controller.reset(keepProjects: true);
      await ref.read(rfiAssignLogControllerProvider.notifier).load();
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Cannot submit',
        message: error.toString().replaceFirst('Bad state: ', ''),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Submit failed',
        message: _failureMessage(error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final RfiAssignFormState form = ref.watch(rfiAssignFormControllerProvider);
    final RfiAssignFormController controller = ref.read(
      rfiAssignFormControllerProvider.notifier,
    );
    if (form.projectError != null && form.projects.isEmpty) {
      return _MessagePane(
        message: _failureMessage(form.projectError!),
        onRefresh: controller.refresh,
        onRetry: controller.refresh,
      );
    }
    final RfiAssignProject? project = _project(form);
    final List<({String id, String label})> contractOptions = form.contracts
        .map(
          (RfiAssignContract item) =>
              (id: item.contractIdFk, label: item.label),
        )
        .toList(growable: false);
    final List<({String id, String label})> structureTypeOptions =
        form.structureTypes
            .map((String type) => (id: type, label: type))
            .toList(growable: false);
    final List<({String id, String label})> structureOptions = form.structures
        .map(
          (RfiAssignStructureOption item) =>
              (id: item.structureId.toString(), label: item.chipLabel),
        )
        .toList(growable: false);
    final List<({String id, String label})> executiveOptions = form.executives
        .map(
          (RfiAssignExecutiveOption item) =>
              (id: item.userId, label: item.label),
        )
        .toList(growable: false);
    final Set<String> selectedStructureIdStrings = form.selectedStructureIds
        .map((int id) => id.toString())
        .toSet();
    final bool busy = form.anyLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        RfiContentLoader(loading: busy && !form.submitting),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: <Widget>[

                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    const double gap = 8;
                    final bool pairRow = constraints.maxWidth >= 360;
                    final double half = pairRow
                        ? (constraints.maxWidth - gap) / 2
                        : constraints.maxWidth;
                    final Widget projectField = SizedBox(
                      width: half,
                      child: _PickerField(
                        label: 'Project',
                        value: project?.label,
                        placeholder: 'Select Project',
                        enabled: !form.loadingProjects,
                        onTap: () => _pickProject(context, form, controller),
                        onClear: project == null
                            ? null
                            : () => controller.selectProject(null),
                      ),
                    );
                    final Widget contractField = SizedBox(
                      width: half,
                      child: _AssignMultiField(
                        label: 'Contract',
                        placeholder: 'Select Contracts',
                        enabled: form.hasProject && !form.loadingContracts,
                        loading: form.loadingContracts,
                        options: contractOptions,
                        selectedIds: form.contractIds,
                        onToggleSelectAll: controller.toggleSelectAllContracts,
                        onOpen: () => _pickMany(
                          context,
                          title: 'Contract',
                          emptyMessage: 'No contracts',
                          options: contractOptions,
                          selected: form.contractIds,
                          onApply: controller.setContracts,
                        ),
                        onRemove: (String id) {
                          final Set<String> next = Set<String>.from(
                            form.contractIds,
                          )..remove(id);
                          controller.setContracts(next);
                        },
                        onClearAll: form.contractIds.isEmpty
                            ? null
                            : () => controller.setContracts(const <String>{}),
                      ),
                    );
                    if (pairRow) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          projectField,
                          const SizedBox(width: gap),
                          Expanded(child: contractField),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        projectField,
                        const SizedBox(height: gap),
                        contractField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    const double gap = 8;
                    final bool pairRow = constraints.maxWidth >= 360;
                    final double half = pairRow
                        ? (constraints.maxWidth - gap) / 2
                        : constraints.maxWidth;
                    final Widget typeField = SizedBox(
                      width: half,
                      child: _AssignMultiField(
                        label: 'Structure Type',
                        placeholder: 'Select Structure Types',
                        enabled: form.hasContracts && !form.loadingStructureTypes,
                        loading: form.loadingStructureTypes,
                        options: structureTypeOptions,
                        selectedIds: form.selectedStructureTypes,
                        onToggleSelectAll:
                            controller.toggleSelectAllStructureTypes,
                        onOpen: () => _pickMany(
                          context,
                          title: 'Structure Type',
                          emptyMessage: 'No structure types',
                          options: structureTypeOptions,
                          selected: form.selectedStructureTypes,
                          onApply: controller.setStructureTypes,
                        ),
                        onRemove: (String id) {
                          final Set<String> next = Set<String>.from(
                            form.selectedStructureTypes,
                          )..remove(id);
                          controller.setStructureTypes(next);
                        },
                        onClearAll: form.selectedStructureTypes.isEmpty
                            ? null
                            : () => controller.setStructureTypes(
                                  const <String>{},
                                ),
                      ),
                    );
                    final Widget structureField = SizedBox(
                      width: half,
                      child: _AssignMultiField(
                        label: 'Structure',
                        placeholder: 'Select Structures',
                        enabled:
                            form.hasStructureTypes && !form.loadingStructures,
                        loading: form.loadingStructures,
                        options: structureOptions,
                        selectedIds: selectedStructureIdStrings,
                        onToggleSelectAll: controller.toggleSelectAllStructures,
                        onOpen: () => _pickMany(
                          context,
                          title: 'Structure',
                          emptyMessage: 'No structures',
                          options: structureOptions,
                          selected: selectedStructureIdStrings,
                          onApply: (Set<String> ids) => controller
                              .setStructureIds(ids.map(int.parse).toSet()),
                        ),
                        onRemove: (String id) {
                          final Set<int> next = Set<int>.from(
                            form.selectedStructureIds,
                          )..remove(int.parse(id));
                          controller.setStructureIds(next);
                        },
                        onClearAll: form.selectedStructureIds.isEmpty
                            ? null
                            : () =>
                                controller.setStructureIds(const <int>{}),
                      ),
                    );
                    if (pairRow) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: typeField),
                          const SizedBox(width: gap),
                          Expanded(child: structureField),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        typeField,
                        const SizedBox(height: gap),
                        structureField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                _AssignMultiField(
                  label: 'Assign Executive',
                  placeholder: 'Select Executives',
                  enabled: form.hasContracts && !form.loadingExecutives,
                  loading: form.loadingExecutives,
                  options: executiveOptions,
                  selectedIds: form.selectedExecutiveIds,
                  onToggleSelectAll: controller.toggleSelectAllExecutives,
                  onOpen: () => _pickMany(
                    context,
                    title: 'Assign Executive',
                    emptyMessage: 'No executives',
                    options: executiveOptions,
                    selected: form.selectedExecutiveIds,
                    onApply: controller.setExecutiveIds,
                  ),
                  onRemove: (String id) {
                    final Set<String> next = Set<String>.from(
                      form.selectedExecutiveIds,
                    )..remove(id);
                    controller.setExecutiveIds(next);
                  },
                  onClearAll: form.selectedExecutiveIds.isEmpty
                      ? null
                      : () => controller.setExecutiveIds(const <String>{}),
                ),
                ..._errorBlock(
                  context,
                  form.projectError,
                  () => controller.refresh(),
                ),
                ..._errorBlock(
                  context,
                  form.contractError,
                  () => controller.reloadContracts(keepSelection: true),
                ),
                ..._errorBlock(
                  context,
                  form.structureTypeError,
                  () => controller.reloadDependents(
                    keepStructureTypes: true,
                    keepExecutives: true,
                  ),
                ),
                ..._errorBlock(
                  context,
                  form.structureError,
                  () => controller.reloadStructures(keepSelection: true),
                ),
                ..._errorBlock(
                  context,
                  form.executiveError,
                  () => controller.reloadDependents(
                    keepStructureTypes: true,
                    keepExecutives: true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    FilledButton(
                      style: const ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll<Color>(
                          AppTheme.railwayRed,
                        ),
                        minimumSize: WidgetStatePropertyAll<Size>(
                          Size(0, AppTheme.fieldHeight),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: WidgetStatePropertyAll<EdgeInsets>(
                          EdgeInsets.symmetric(horizontal: 20),
                        ),
                      ),
                      onPressed: busy ? null : () => _submit(controller),
                      child: form.submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Submit'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      style: const ButtonStyle(
                        minimumSize: WidgetStatePropertyAll<Size>(
                          Size(0, AppTheme.fieldHeight),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: WidgetStatePropertyAll<EdgeInsets>(
                          EdgeInsets.symmetric(horizontal: 20),
                        ),
                      ),
                      onPressed: busy
                          ? null
                          : () => controller.reset(keepProjects: true),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Note: Executive assignment is applicable only to RFIs under '
                  'the WORK and QUALITY_OR_SAFETY categories.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppPalette.of(context).mutedText,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickProject(
    BuildContext context,
    RfiAssignFormState form,
    RfiAssignFormController controller,
  ) async {
    final String? id = await _pick(
      context,
      title: 'Project',
      emptyMessage: 'No projects',
      options: form.projects
          .map(
            (RfiAssignProject item) => (id: item.projectId, label: item.label),
          )
          .toList(growable: false),
      selectedId: form.projectId,
    );
    if (!context.mounted || id == null || id == form.projectId) {
      return;
    }
    await controller.selectProject(id);
  }
}

List<Widget> _errorBlock(
  BuildContext context,
  Object? error,
  VoidCallback onRetry,
) {
  if (error == null) {
    return const <Widget>[];
  }
  return <Widget>[
    const SizedBox(height: 12),
    Text(
      _failureMessage(error),
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppTheme.railwayRed),
    ),
    const SizedBox(height: 8),
    Align(
      alignment: Alignment.centerLeft,
      child: _SmallButton(label: 'Retry', filled: false, onPressed: onRetry),
    ),
  ];
}

class _AssignMultiField extends StatelessWidget {
  const _AssignMultiField({
    required this.label,
    required this.placeholder,
    required this.enabled,
    required this.loading,
    required this.options,
    required this.selectedIds,
    required this.onToggleSelectAll,
    required this.onOpen,
    required this.onRemove,
    required this.onClearAll,
  });

  final String label;
  final String placeholder;
  final bool enabled;
  final bool loading;
  final List<({String id, String label})> options;
  final Set<String> selectedIds;
  final VoidCallback onToggleSelectAll;
  final VoidCallback onOpen;
  final void Function(String id) onRemove;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final int total = options.length;
    final int selected = selectedIds
        .where((String id) => options.any((option) => option.id == id))
        .length;
    final bool? selectAllValue = total == 0
        ? false
        : selected == 0
        ? false
        : selected == total
        ? true
        : null;
    final List<({String id, String label})> chosen = options
        .where((option) => selectedIds.contains(option.id))
        .toList(growable: false);

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (total > 0)
                InkWell(
                  onTap: enabled ? onToggleSelectAll : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            tristate: true,
                            value: selectAllValue,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onChanged: enabled
                                ? (_) => onToggleSelectAll()
                                : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Select All $selected/$total',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Material(
            color: dark ? const Color(0xFF122844) : AppTheme.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? onOpen : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: chosen.isEmpty
                          ? Text(
                              placeholder,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: palette.mutedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                            )
                          : Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                for (final ({String id, String label}) chip
                                    in chosen)
                                  InputChip(
                                    label: Text(
                                      chip.label,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    onDeleted: enabled
                                        ? () => onRemove(chip.id)
                                        : null,
                                  ),
                              ],
                            ),
                    ),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 4, right: 8),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    if (onClearAll != null)
                      IconButton(
                        tooltip: 'Clear $label',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                        onPressed: enabled ? onClearAll : null,
                        icon: const Icon(Icons.close_rounded, size: 16),
                      ),
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 4),
                      child: Icon(Icons.arrow_drop_down_rounded, size: 22),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickMany(
  BuildContext context, {
  required String title,
  required String emptyMessage,
  required List<({String id, String label})> options,
  required Set<String> selected,
  required void Function(Set<String> ids) onApply,
}) async {
  if (options.isEmpty) {
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: title,
      message: emptyMessage,
    );
    return;
  }
  final Set<String>? result = await showModalBottomSheet<Set<String>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      return _MultiPickSheet(
        title: title,
        options: options,
        initial: Set<String>.from(selected),
      );
    },
  );
  if (result == null) {
    return;
  }
  onApply(result);
}

class _MultiPickSheet extends StatefulWidget {
  const _MultiPickSheet({
    required this.title,
    required this.options,
    required this.initial,
  });

  final String title;
  final List<({String id, String label})> options;
  final Set<String> initial;

  @override
  State<_MultiPickSheet> createState() => _MultiPickSheetState();
}

class _MultiPickSheetState extends State<_MultiPickSheet> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initial);
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.75;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: widget.options.length,
                itemBuilder: (BuildContext context, int index) {
                  final ({String id, String label}) option =
                      widget.options[index];
                  return CheckboxListTile(
                    value: _selected.contains(option.id),
                    title: Text(option.label),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (bool? checked) {
                      setState(() {
                        if (checked == true) {
                          _selected.add(option.id);
                        } else {
                          _selected.remove(option.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, _selected),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogTab extends ConsumerStatefulWidget {
  const _LogTab();

  @override
  ConsumerState<_LogTab> createState() => _LogTabState();
}

class _LogTabState extends ConsumerState<_LogTab> {
  final TextEditingController _search = TextEditingController();
  int? _deletingId;
  int _pageSize = TablePage.compactDefaultPageSize;
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(rfiAssignLogControllerProvider.notifier).load();
  }

  Future<void> _delete(RfiAssignExecutiveLog row) async {
    final int? id = row.id;
    if (id == null || _deletingId != null) {
      return;
    }
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Delete assignment',
      message: 'Delete this assigned executive?',
      primaryLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _deletingId = id);
    try {
      await ref
          .read(rfiAssignLogControllerProvider.notifier)
          .deleteAssignment(id);
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Deleted',
        message: 'The assignment was deleted.',
      );
      if (!mounted) {
        return;
      }
      await _refresh();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Delete failed',
        message: _failureMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final RfiAssignLogState log = ref.watch(rfiAssignLogControllerProvider);
    final List<RfiAssignExecutiveLog> visible = log.rows
        .where((RfiAssignExecutiveLog row) => _matches(row, _search.text))
        .toList(growable: false);
    final bool showSearch = log.error == null;
    final TablePage<RfiAssignExecutiveLog> tablePage = TablePage.slice(
      visible,
      page: _page,
      pageSize: _pageSize,
    );
    if (tablePage.page != _page) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page != tablePage.page) {
          setState(() => _page = tablePage.page);
        }
      });
    }
    final bool showFooter =
        log.error == null && !(log.loading && log.rows.isEmpty);

    return PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: log.loading),
          if (showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    _countLabel(visible.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppPalette.of(context).mutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() => _page = 1),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear',
                              onPressed: () {
                                _search.clear();
                                setState(() => _page = 1);
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: _body(log, tablePage.items),
      footer: showFooter
          ? TablePaginationFooter(
              label: tablePage.label,
              total: tablePage.total,
              page: tablePage.page,
              pageCount: tablePage.pageCount,
              pageSize: _pageSize,
              onPageChanged: (int page) => setState(() => _page = page),
              onPageSizeChanged: (int size) => setState(() {
                _pageSize = size;
                _page = 1;
              }),
            )
          : null,
    );
  }

  Widget _body(RfiAssignLogState log, List<RfiAssignExecutiveLog> visible) {
    if (log.error != null) {
      return _MessagePane(
        message: _failureMessage(log.error!),
        onRetry: _refresh,
      );
    }
    if (log.loading && log.rows.isEmpty) {
      return const _FillScroll(minHeight: 240, child: SizedBox.shrink());
    }
    if (visible.isEmpty) {
      return _MessagePane(
        message: log.rows.isEmpty
            ? 'No assignments found.'
            : 'No matching assignments.',
        onRetry: log.rows.isEmpty ? _refresh : null,
      );
    }
    return RfiAssignExecutiveTable(
      rows: visible,
      onDelete: _delete,
      deletingId: _deletingId,
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onTap,
    required this.onClear,
    this.placeholder = 'Select...',
  });

  final String label;
  final String? value;
  final String placeholder;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool chosen = value != null && value!.isNotEmpty;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Material(
            color: dark ? const Color(0xFF122844) : AppTheme.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        chosen ? value! : placeholder,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: chosen ? null : palette.mutedText,
                          fontWeight: chosen
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (onClear != null)
                      IconButton(
                        tooltip: 'Clear $label',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                        onPressed: enabled ? onClear : null,
                        icon: const Icon(Icons.close_rounded, size: 16),
                      ),
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 4),
                      child: Icon(Icons.arrow_drop_down_rounded, size: 22),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.onPressed,
    required this.filled,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    const ButtonStyle style = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: WidgetStatePropertyAll<Size>(Size(0, 32)),
      padding: WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: 10),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle>(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
    if (!filled) {
      return OutlinedButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      );
    }
    return FilledButton(style: style, onPressed: onPressed, child: Text(label));
  }
}

class _MessagePane extends StatelessWidget {
  const _MessagePane({
    required this.message,
    required this.onRetry,
    this.onRefresh,
  });

  final String message;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : 0;
        final Future<void> Function()? refresh = onRefresh;
        final Widget body = _FillScroll(
          minHeight: minHeight,
          physics: refresh == null
              ? const ClampingScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(message, textAlign: TextAlign.center),
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: 12),
                    _SmallButton(
                      label: 'Retry',
                      filled: true,
                      onPressed: onRetry,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        if (refresh == null) {
          return body;
        }
        return RefreshIndicator(onRefresh: refresh, child: body);
      },
    );
  }
}

class _FillScroll extends StatelessWidget {
  const _FillScroll({
    required this.child,
    required this.minHeight,
    this.physics = const ClampingScrollPhysics(),
  });

  final Widget child;
  final double minHeight;
  final ScrollPhysics physics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : minHeight;
        final Widget view = SingleChildScrollView(
          physics: physics,
          child: SizedBox(height: math.max(height, minHeight), child: child),
        );
        if (physics is! ClampingScrollPhysics) {
          return view;
        }
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(overscroll: false, physics: const ClampingScrollPhysics()),
          child: view,
        );
      },
    );
  }
}

Future<String?> _pick(
  BuildContext context, {
  required String title,
  required String emptyMessage,
  required List<({String id, String label})> options,
  required String? selectedId,
}) async {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.6;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: options.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(emptyMessage),
                )
              : ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        title,
                        style: Theme.of(sheetContext).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    for (final ({String id, String label}) option in options)
                      ListTile(
                        title: Text(option.label),
                        trailing: option.id == selectedId
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, option.id),
                      ),
                  ],
                ),
        ),
      );
    },
  );
}

RfiAssignProject? _project(RfiAssignFormState form) {
  final String? id = form.projectId;
  if (id == null) {
    return null;
  }
  for (final RfiAssignProject project in form.projects) {
    if (project.projectId == id) {
      return project;
    }
  }
  return null;
}

bool _matches(RfiAssignExecutiveLog row, String query) {
  final String needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return true;
  }
  final List<String> parts = <String>[
    row.contract,
    row.structureType,
    row.structure,
    row.assignedExecutive,
  ];
  return parts.any((String part) => part.toLowerCase().contains(needle));
}

String _countLabel(int count) {
  if (count == 1) {
    return '1 record total';
  }
  return '$count records total';
}

String _failureMessage(Object error) {
  if (error is DioException) {
    return userFriendlyErrorMessage(error);
  }
  return error.toString();
}

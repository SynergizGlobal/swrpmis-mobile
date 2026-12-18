import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_filter_section.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/providers/activity_register_provider.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_cell_edit_sheet.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_clear_actuals_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_delete_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_revisions_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_view_dialog.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_table.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_clear_button.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_field.dart';

class ActivityRegisterListView extends ConsumerStatefulWidget {
  const ActivityRegisterListView({super.key});

  @override
  ConsumerState<ActivityRegisterListView> createState() =>
      _ActivityRegisterListViewState();
}

class _ActivityRegisterListViewState
    extends ConsumerState<ActivityRegisterListView> {
  final TextEditingController _search = TextEditingController();
  final GlobalKey<AppFilterSectionState> _filtersKey =
      GlobalKey<AppFilterSectionState>();
  Timer? _searchDebounce;
  int _page = 1;
  int _pageSize = TablePage.defaultPageSize;
  bool _blocking = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    setState(() {});
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      setState(() => _page = 1);
      ref.read(activityRegisterControllerProvider.notifier).setSearch(value);
    });
  }

  Future<void> _showError(String title, Object error) {
    return AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: title,
      message: activityRegisterDialogMessage(error),
    );
  }

  Future<void> _onAction(ActivityRow row, ActivityRegisterAction action) async {
    switch (action) {
      case ActivityRegisterAction.view:
        await _openView(row);
      case ActivityRegisterAction.revisions:
        await _openRevisions(row);
      case ActivityRegisterAction.edit:
        await _editCell(row, ActivityRegisterCellField.unit);
      case ActivityRegisterAction.delete:
        await _delete(row);
      case ActivityRegisterAction.clearActuals:
        await _clearActuals(row);
    }
  }

  Future<T?> _loadBlocking<T>(Future<T> Function() load) async {
    setState(() => _blocking = true);
    try {
      return await load();
    } finally {
      if (mounted) {
        setState(() => _blocking = false);
      }
    }
  }

  Future<void> _openView(ActivityRow row) async {
    final ActivityRegisterRemoteDataSource source = ref.read(
      activityRegisterRemoteDataSourceProvider,
    );
    final List<Object>? results;
    try {
      results = await _loadBlocking(
        () => Future.wait<Object>(<Future<Object>>[
          source.fetchActivity(row.activityId),
          source.fetchLinkedRfis(row.activityId),
        ]),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await _showError('Unable to view activity', error);
      await _reloadIfMissing(error);
      return;
    }
    if (!mounted || results == null) {
      return;
    }
    await showActivityRegisterViewDialog(
      context,
      activity: results[0] as ActivityRow,
      rfis: results[1] as List<ActivityLinkedRfi>,
    );
  }

  Future<void> _openRevisions(ActivityRow row) async {
    final List<ActivityRevision>? revisions;
    try {
      revisions = await _loadBlocking(
        () => ref
            .read(activityRegisterRemoteDataSourceProvider)
            .fetchRevisions(row.activityId),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await _showError('Unable to load revisions', error);
      await _reloadIfMissing(error);
      return;
    }
    if (!mounted || revisions == null) {
      return;
    }
    await showActivityRegisterRevisionsDialog(
      context,
      activity: row,
      revisions: revisions,
    );
  }

  Future<void> _reloadIfMissing(Object error) async {
    if (!mounted) {
      return;
    }
    if (error is DioException && error.response?.statusCode == 404) {
      await ref
          .read(activityRegisterControllerProvider.notifier)
          .reloadAfterMutation();
    }
  }

  /// Unit, scope, and expected-date icons open the same form.
  Future<void> _editCell(ActivityRow row, ActivityRegisterCellField _) async {
    if (!ref
        .read(activityRegisterControllerProvider)
        .snapshot
        .permissions
        .canEdit) {
      return;
    }
    setState(() => _blocking = true);
    final ActivityRegisterRemoteDataSource source = ref.read(
      activityRegisterRemoteDataSourceProvider,
    );
    final List<String> units;
    try {
      units = await source.fetchUnits();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _blocking = false);
      await _showError('Unable to edit', error);
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _blocking = false);
    final ActivityRegisterCellEditResult? result =
        await showActivityRegisterCellEditSheet(
          context,
          row: row,
          units: units,
          onSave: (ActivityEditDraft draft) {
            return source.updateActivity(
              activityId: row.activityId,
              draft: draft,
            );
          },
        );
    if (!mounted || result == null) {
      return;
    }
    await ref
        .read(activityRegisterControllerProvider.notifier)
        .reloadAfterMutation();
  }

  Future<void> _delete(ActivityRow row) async {
    if (!row.canDelete) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Cannot delete',
        message:
            'This activity has actuals recorded and cannot be deleted. Clear the actuals first.',
      );
      return;
    }
    final String? message = await showActivityRegisterDeleteDialog(
      context,
      activity: row,
      onDelete: (String reason) {
        return ref
            .read(activityRegisterRemoteDataSourceProvider)
            .deleteActivity(activityId: row.activityId, reason: reason);
      },
    );
    if (!mounted || message == null) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.success,
      title: 'Deleted',
      message: message,
    );
    if (!mounted) {
      return;
    }
    await ref
        .read(activityRegisterControllerProvider.notifier)
        .reloadAfterMutation();
  }

  Future<void> _clearActuals(ActivityRow row) async {
    if (!row.canClearActuals) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Cannot clear actuals',
        message: 'This activity has no actuals to clear',
      );
      return;
    }
    final ActivityRegisterRemoteDataSource source = ref.read(
      activityRegisterRemoteDataSourceProvider,
    );
    final List<ActivityClearableRfi>? rfis;
    try {
      rfis = await _loadBlocking(
        () => source.fetchClearableRfis(row.activityId),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await _showError('Unable to load clearable RFIs', error);
      await _reloadIfMissing(error);
      return;
    }
    if (!mounted || rfis == null) {
      return;
    }
    final ActivityRegisterClearActualsRequest? request =
        await showActivityRegisterClearActualsDialog(
          context,
          activity: row,
          rfis: rfis,
        );
    if (!mounted || request == null) {
      return;
    }
    final String? message;
    try {
      message = await _loadBlocking(
        () => source.clearActuals(
          activityId: row.activityId,
          clearType: request.clearType,
          keys: request.keys,
          reason: request.reason,
        ),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await _showError('Unable to clear actuals', error);
      return;
    }
    if (!mounted || message == null) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.success,
      title: 'Actuals cleared',
      message: message,
    );
    if (!mounted) {
      return;
    }
    await ref
        .read(activityRegisterControllerProvider.notifier)
        .reloadAfterMutation();
  }

  Future<void> _load() async {
    setState(() => _page = 1);
    _filtersKey.currentState?.collapse();
    await ref
        .read(activityRegisterControllerProvider.notifier)
        .loadActivities();
    final ActivityRegisterState state = ref.read(
      activityRegisterControllerProvider,
    );
    if (!mounted || state.error == null) {
      return;
    }
    await _showError('Unable to load activities', state.error!);
  }

  @override
  Widget build(BuildContext context) {
    final ActivityRegisterState state = ref.watch(
      activityRegisterControllerProvider,
    );
    // Initial state is loading before contracts exist, which used to build an
    // empty table and then swap it for the search prompt when bootstrap ended.
    final bool bootstrapping =
        !state.bootstrapped ||
        (state.loading &&
            !state.snapshot.loaded &&
            state.snapshot.contracts.isEmpty);
    if (bootstrapping) {
      return const AppFullscreenLoader();
    }

    final ActivityRegisterPermissions permissions = state.snapshot.permissions;

    if (state.bootstrapped && state.error != null && !state.snapshot.loaded) {
      final bool hasContracts = state.snapshot.contracts.isNotEmpty;
      if (!hasContracts) {
        return _CenteredMessage(
          title: 'Unable to open Activity Register',
          message: activityRegisterDialogMessage(state.error!),
          onRetry: () =>
              ref.read(activityRegisterControllerProvider.notifier).bootstrap(),
        );
      }
    }

    if (state.bootstrapped && !permissions.canView && state.error == null) {
      return _CenteredMessage(
        title: 'No access',
        message: 'You do not have access to Activity Register.',
        onRetry: () =>
            ref.read(activityRegisterControllerProvider.notifier).bootstrap(),
      );
    }

    final List<ActivityRow> filtered = state.snapshot.activities
        .where(
          (ActivityRow row) => activityRegisterMatchesSearch(
            ActivitySearchFields(
              taskCode: row.taskCode,
              component: row.component,
              componentId: row.componentId,
              activityName: row.activityName,
              unit: row.unit,
            ),
            state.query.search,
          ),
        )
        .toList(growable: false);
    final TablePage<ActivityRow> page = TablePage.slice(
      filtered,
      page: _page,
      pageSize: _pageSize,
    );
    if (page.page != _page) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page != page.page) {
          setState(() => _page = page.page);
        }
      });
    }

    final bool failedBootstrap =
        state.error != null && state.snapshot.contracts.isEmpty;
    final bool showFooter = state.snapshot.loaded && !failedBootstrap;
    final List<ActivityRegisterOption> projects = state.snapshot
        .projectsFromContracts();
    final List<ActivityRegisterOption> contracts = state.snapshot
        .contractsForProject(state.query.projectId);

    final Widget shell = PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: state.loadingFilters && !state.loading),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppFilterSection(
                  key: _filtersKey,
                  activeCount: AppFilterSection.countActive(<String?>[
                    state.query.projectId,
                    state.query.contractId,
                    state.query.structureType,
                    state.query.structure,
                  ]),
                  child: _FilterBar(
                    state: state,
                    projects: projects,
                    contracts: contracts,
                    enabled: !state.loading,
                    onProject: (String? id) {
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .selectProject(id ?? '');
                    },
                    onContract: (String? id) {
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .selectContract(id ?? '');
                    },
                    onStructureType: (String? id) {
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .selectStructureType(id ?? '');
                    },
                    onStructure: (String? value) {
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .selectStructure(value ?? '');
                    },
                    onReset: () async {
                      _search.clear();
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .clearFilters();
                      await ref
                          .read(activityRegisterControllerProvider.notifier)
                          .bootstrap();
                    },
                    onSearch: state.query.canLoad && !state.loading
                        ? _load
                        : null,
                  ),
                ),
                if (state.snapshot.loaded) ...<Widget>[
                  const SizedBox(height: 8),
                  _ListToolbar(
                    pageSize: _pageSize,
                    searchController: _search,
                    enabled: !state.loading,
                    onPageSizeChanged: (int size) {
                      setState(() {
                        _pageSize = size;
                        _page = 1;
                      });
                    },
                    onSearchChanged: _onSearchChanged,
                    onSearchClear: () {
                      _search.clear();
                      _onSearchChanged('');
                      setState(() {});
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      body: state.snapshot.loaded
          ? ActivityRegisterTable(
              rows: page.items,
              startSerial: (page.page - 1) * page.pageSize,
              columns: activityRegisterTableColumns(
                permissions: permissions,
                onAction: _onAction,
                onCellEdit: permissions.canEdit ? _editCell : null,
              ),
              emptyMessage: 'No activities match the current filters.',
            )
          : state.loading
          ? const AppFullscreenLoader()
          : const _CenteredMessage(
              title: 'Search activities',
              message:
                  'Select Project and Contract, then tap Search. Structure Type and Structure are optional.',
            ),
      footer: showFooter
          ? TablePaginationFooter(
              showPageSize: false,
              label: activityRegisterEntriesLabel(
                from: page.total == 0 ? 0 : page.start + 1,
                to: page.end,
                total: page.total,
              ),
              total: page.total,
              page: page.page,
              pageCount: page.pageCount,
              pageSize: page.pageSize,
              onPageChanged: (int next) => setState(() => _page = next),
              onPageSizeChanged: (int size) {
                setState(() {
                  _pageSize = size;
                  _page = 1;
                });
              },
            )
          : null,
    );
    if (_blocking || (state.loading && state.snapshot.loaded)) {
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[shell, const AppFullscreenLoader.blocking()],
      );
    }
    return shell;
  }
}

class _ListToolbar extends StatelessWidget {
  const _ListToolbar({
    required this.pageSize,
    required this.searchController,
    required this.enabled,
    required this.onPageSizeChanged,
    required this.onSearchChanged,
    required this.onSearchClear,
  });

  final int pageSize;
  final TextEditingController searchController;
  final bool enabled;
  final ValueChanged<int> onPageSizeChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;

  @override
  Widget build(BuildContext context) {
    final int size = TablePage.pageSizes.contains(pageSize)
        ? pageSize
        : TablePage.defaultPageSize;
    final TextStyle control =
        Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700) ??
        const TextStyle(fontWeight: FontWeight.w700, fontSize: 12);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            _ShowEntries(
              pageSize: size,
              style: control,
              onChanged: onPageSizeChanged,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search..',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: onSearchClear,
                          icon: const Icon(Icons.clear_rounded, size: 18),
                        ),
                  filled: true,
                  fillColor: AppPalette.of(context).fieldFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colors.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colors.outline),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShowEntries extends StatelessWidget {
  const _ShowEntries({
    required this.pageSize,
    required this.style,
    required this.onChanged,
  });

  final int pageSize;
  final TextStyle style;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('Show', style: style),
        const SizedBox(width: 4),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(8),
            color: AppPalette.of(context).fieldFill,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: pageSize,
                isDense: true,
                iconSize: 18,
                style: style,
                items: <DropdownMenuItem<int>>[
                  for (final int entrySize in TablePage.pageSizes)
                    DropdownMenuItem<int>(
                      value: entrySize,
                      child: Text('$entrySize'),
                    ),
                ],
                onChanged: (int? next) {
                  if (next != null && next != pageSize) {
                    onChanged(next);
                  }
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text('entries', style: style),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.state,
    required this.projects,
    required this.contracts,
    required this.enabled,
    required this.onProject,
    required this.onContract,
    required this.onStructureType,
    required this.onStructure,
    required this.onReset,
    required this.onSearch,
  });

  final ActivityRegisterState state;
  final List<ActivityRegisterOption> projects;
  final List<ActivityRegisterOption> contracts;
  final bool enabled;
  final ValueChanged<String?> onProject;
  final ValueChanged<String?> onContract;
  final ValueChanged<String?> onStructureType;
  final ValueChanged<String?> onStructure;
  final Future<void> Function() onReset;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final List<RfiFilterOption> projectOptions = <RfiFilterOption>[
      for (final ActivityRegisterOption row in projects)
        RfiFilterOption(id: row.id, label: row.label),
    ];
    final List<RfiFilterOption> contractOptions = <RfiFilterOption>[
      for (final ActivityRegisterOption row in contracts)
        RfiFilterOption(id: row.id, label: row.label),
    ];
    final List<RfiFilterOption> structureTypeOptions = <RfiFilterOption>[
      for (final ActivityRegisterOption row in state.snapshot.structureTypes)
        RfiFilterOption(id: row.id, label: row.label),
    ];
    // Activities query uses structure display name; expose label as option id.
    final List<RfiFilterOption> structureOptions = <RfiFilterOption>[
      for (final ActivityRegisterOption row in state.snapshot.structures)
        RfiFilterOption(
          id: row.label.isNotEmpty ? row.label : row.id,
          label: row.label.isNotEmpty ? row.label : row.id,
        ),
    ];

    final bool projectSelected = state.query.projectId.isNotEmpty;
    final bool contractSelected = state.query.contractId.isNotEmpty;
    final bool structureTypeSelected = state.query.structureType.isNotEmpty;
    final bool contractEnabled = enabled && projectSelected;
    final bool structureTypeEnabled = enabled && contractSelected;
    final bool structureEnabled = enabled && structureTypeSelected;

    String? labelFor(List<RfiFilterOption> options, String id) {
      for (final RfiFilterOption option in options) {
        if (option.id == id) {
          return option.label;
        }
      }
      return id.isEmpty ? null : id;
    }

    Widget maybeDisabled({required bool active, required Widget child}) {
      if (active) {
        return child;
      }
      return IgnorePointer(child: Opacity(opacity: 0.55, child: child));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: RfiFilterField(
                label: 'Project *',
                value: labelFor(projectOptions, state.query.projectId),
                options: projectOptions,
                selectedId: state.query.projectId.isEmpty
                    ? null
                    : state.query.projectId,
                onClear: state.query.projectId.isEmpty || !enabled
                    ? null
                    : () => onProject(null),
                onPick: enabled
                    ? (RfiFilterOption option) => onProject(option.id)
                    : (_) {},
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: maybeDisabled(
                active: contractEnabled,
                child: RfiFilterField(
                  label: 'Contract *',
                  value: labelFor(contractOptions, state.query.contractId),
                  options: contractOptions,
                  selectedId: state.query.contractId.isEmpty
                      ? null
                      : state.query.contractId,
                  onClear: state.query.contractId.isEmpty || !contractEnabled
                      ? null
                      : () => onContract(null),
                  onPick: contractEnabled
                      ? (RfiFilterOption option) => onContract(option.id)
                      : (_) {},
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: maybeDisabled(
                active: structureTypeEnabled,
                child: RfiFilterField(
                  label: 'Structure Type',
                  emptyLabel: 'All',
                  value: labelFor(
                    structureTypeOptions,
                    state.query.structureType,
                  ),
                  options: structureTypeOptions,
                  selectedId: state.query.structureType.isEmpty
                      ? null
                      : state.query.structureType,
                  onClear:
                      state.query.structureType.isEmpty || !structureTypeEnabled
                      ? null
                      : () => onStructureType(null),
                  onPick: structureTypeEnabled
                      ? (RfiFilterOption option) => onStructureType(option.id)
                      : (_) {},
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: maybeDisabled(
                active: structureEnabled,
                child: RfiFilterField(
                  label: 'Structure',
                  emptyLabel: 'All',
                  value: labelFor(structureOptions, state.query.structure),
                  options: structureOptions,
                  selectedId: state.query.structure.isEmpty
                      ? null
                      : state.query.structure,
                  onClear: state.query.structure.isEmpty || !structureEnabled
                      ? null
                      : () => onStructure(null),
                  onPick: structureEnabled
                      ? (RfiFilterOption option) => onStructure(option.id)
                      : (_) {},
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: AppTheme.fieldHeight,
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onSearch,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(0, AppTheme.fieldHeight),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text('Search'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 96,
                child: RfiFilterClearButton(
                  label: 'Reset',
                  onPressed: enabled ? () => onReset() : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.mutedText,
                height: 1.35,
              ),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 14),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

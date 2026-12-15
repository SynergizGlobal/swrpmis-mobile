import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_filter_section.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_clear_actuals_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_edit_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_revisions_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/pages/activity_register_view_page.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/providers/activity_register_provider.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_delete_dialog.dart';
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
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
      message: error is DioException
          ? userFriendlyErrorMessage(error)
          : error.toString(),
    );
  }

  Future<void> _onAction(ActivityRow row, ActivityRegisterAction action) async {
    switch (action) {
      case ActivityRegisterAction.view:
        await context.push(
          ActivityRegisterViewPage.locationFor(row.activityId),
        );
      case ActivityRegisterAction.revisions:
        await context.push(
          ActivityRegisterRevisionsPage.locationFor(row.activityId),
        );
      case ActivityRegisterAction.edit:
        await _openEdit(row);
      case ActivityRegisterAction.delete:
        await _delete(row);
      case ActivityRegisterAction.clearActuals:
        final Object? cleared = await context.push<Object?>(
          ActivityRegisterClearActualsPage.locationFor(row.activityId),
        );
        if (cleared == true && mounted) {
          await ref
              .read(activityRegisterControllerProvider.notifier)
              .reloadAfterMutation();
        }
    }
  }

  Future<void> _openEdit(ActivityRow row) async {
    // Concurrent edit: reload before opening Edit (last-write-wins).
    try {
      final ActivityRow fresh = await ref
          .read(activityRegisterRemoteDataSourceProvider)
          .fetchActivity(row.activityId);
      if (!mounted) {
        return;
      }
      final Object? saved = await context.push<Object?>(
        ActivityRegisterEditPage.locationFor(fresh.activityId),
        extra: fresh,
      );
      if (saved == true && mounted) {
        await ref
            .read(activityRegisterControllerProvider.notifier)
            .reloadAfterMutation();
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await _showError('Unable to open Edit', error);
      if (error is DioException && error.response?.statusCode == 404) {
        await ref
            .read(activityRegisterControllerProvider.notifier)
            .reloadAfterMutation();
      }
    }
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
      taskCode: row.taskCode,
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
    final ActivityRegisterPermissions permissions = state.snapshot.permissions;

    if (state.bootstrapped && state.error != null && !state.snapshot.loaded) {
      final bool hasContracts = state.snapshot.contracts.isNotEmpty;
      if (!hasContracts) {
        return _CenteredMessage(
          title: 'Unable to open Activity Register',
          message: state.error is DioException
              ? userFriendlyErrorMessage(state.error! as DioException)
              : state.error.toString(),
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
    final bool showFooter =
        state.snapshot.loaded && !state.loading && !failedBootstrap;
    final List<ActivityRegisterOption> projects = state.snapshot
        .projectsFromContracts();
    final List<ActivityRegisterOption> contracts = state.snapshot
        .contractsForProject(state.query.projectId);

    return PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: state.loading || state.loadingFilters),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppFilterSection(
                  key: _filtersKey,
                  initiallyExpanded: true,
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
                    onReset: () {
                      _search.clear();
                      setState(() => _page = 1);
                      ref
                          .read(activityRegisterControllerProvider.notifier)
                          .clearFilters();
                    },
                    onSearch: state.query.canLoad && !state.loading
                        ? _load
                        : null,
                  ),
                ),
                if (state.snapshot.loaded) ...<Widget>[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search..',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _search.clear();
                                _onSearchChanged('');
                                setState(() {});
                              },
                              icon: const Icon(Icons.clear_rounded, size: 18),
                            ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      body: !state.snapshot.loaded && !state.loading
          ? const _CenteredMessage(
              title: 'Search activities',
              message:
                  'Select Project and Contract, then tap Search. Structure Type and Structure are optional.',
            )
          : ActivityRegisterTable(
              rows: page.items,
              startSerial: (page.page - 1) * page.pageSize,
              columns: activityRegisterTableColumns(
                permissions: permissions,
                onAction: _onAction,
              ),
              emptyMessage: state.loading
                  ? 'Loading…'
                  : 'No activities match the current filters.',
            ),
      footer: showFooter
          ? TablePaginationFooter(
              label: page.label,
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
  final VoidCallback onReset;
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
                  onPressed: enabled ? onReset : null,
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

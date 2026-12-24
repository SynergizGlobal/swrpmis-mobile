import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_as_of.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_filter_section.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_dashboard_card.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_inspection_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_dashboard_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_inspection_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/rfi_inspection_start.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_change_executive_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_delete_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_clear_button.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_field.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_send_for_validation_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_table.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_upload_attachment_dialog.dart';

class RfiInspectionView extends ConsumerStatefulWidget {
  const RfiInspectionView({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  ConsumerState<RfiInspectionView> createState() => _RfiInspectionViewState();
}

class _RfiInspectionViewState extends ConsumerState<RfiInspectionView> {
  final TextEditingController _search = TextEditingController();
  bool _submitting = false;
  bool _closing = false;
  int _pageSize = TablePage.compactDefaultPageSize;
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(rfiInspectionControllerProvider.notifier).load();
  }

  Future<void> _submitReady() async {
    if (_submitting) {
      return;
    }
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Submit Next 15 Ready RFIs',
      message: 'Submit the next 15 ready RFIs?',
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _submitting = true);
    try {
      final RfiBulkSubmitResult result = await ref
          .read(rfiInspectionControllerProvider.notifier)
          .submitReady();
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: result.allSucceeded
            ? AppDialogVariant.success
            : AppDialogVariant.warning,
        title: result.allSucceeded ? 'Submitted' : 'Submitted with failures',
        message: result.message,
      );
      if (!mounted) {
        return;
      }
      await ref.read(rfiInspectionControllerProvider.notifier).refreshDetails();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Submit failed',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final RfiInspectionState inspection = ref.watch(
      rfiInspectionControllerProvider,
    );
    final AuthSession? session = ref.watch(authControllerProvider).valueOrNull;
    final RfiUserRole role = RfiUserRoleResolver.fromFields(
      userTypeFk: session?.userTypeFk ?? '',
      userRoleNameFk: session?.userRoleNameFk ?? '',
    );
    final List<RfiInspectionRow> loaded = inspection.catalog.rows;
    final List<RfiInspectionRow> visible = loaded
        .where((RfiInspectionRow row) => _matches(row, _search.text))
        .toList(growable: false);
    final bool hasError = inspection.error != null;
    final bool showSearch = !hasError;
    final TablePage<RfiInspectionRow> tablePage = TablePage.slice(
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
        inspection.error == null &&
        !(inspection.loading && inspection.catalog.rows.isEmpty);

    return PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: inspection.loading || _closing),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const OfflineAsOfLine(module: 'rfi_inspection'),
                if (widget.showTitle)
                  Text(
                    'Inspection',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (showSearch) ...<Widget>[
                  if (widget.showTitle) const SizedBox(height: 2),
                  Text(
                    _countLabel(visible.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppPalette.of(context).mutedText,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                AppFilterSection(
                  activeCount: AppFilterSection.countActive(<String?>[
                    inspection.filter.rfiCategory,
                    inspection.filter.projectId,
                    inspection.filter.contractId,
                    inspection.filter.structureType,
                    inspection.filter.structureId?.toString(),
                    inspection.filter.itemId?.toString(),
                    inspection.filter.materialId?.toString(),
                    inspection.filter.qualityOrSafetyId?.toString(),
                  ]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _FilterBar(
                        state: inspection,
                        enabled: !inspection.loading && !_submitting,
                        onClearFilters: () => ref
                            .read(rfiInspectionControllerProvider.notifier)
                            .clearFilters(),
                        onSubmit: _submitReady,
                        submitting: _submitting,
                      ),
                      if (rfiDashboardStatusCaption(
                            inspection.filter.filterStatus,
                          )
                          case final String statusCaption) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          statusCaption,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppPalette.of(context).mutedText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                      if (showSearch) ...<Widget>[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() => _page = 1),
                          decoration: InputDecoration(
                            hintText: 'Search RFI...',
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _body(context, inspection, tablePage.items, role),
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

  Widget _body(
    BuildContext context,
    RfiInspectionState inspection,
    List<RfiInspectionRow> visible,
    RfiUserRole role,
  ) {
    if (inspection.error != null && inspection.catalog.rows.isEmpty) {
      return _scrollMessage(
        message: inspection.error is DioException
            ? userFriendlyErrorMessage(inspection.error! as DioException)
            : inspection.error.toString(),
        onRetry: _refresh,
      );
    }
    if (inspection.loading && inspection.catalog.rows.isEmpty) {
      return const _FillScroll(minHeight: 240, child: SizedBox.shrink());
    }
    if (inspection.error != null) {
      return _scrollMessage(
        message: inspection.error is DioException
            ? userFriendlyErrorMessage(inspection.error! as DioException)
            : inspection.error.toString(),
        onRetry: _refresh,
      );
    }
    if (visible.isEmpty) {
      return _scrollMessage(
        message: inspection.catalog.rows.isEmpty
            ? 'No inspections found.'
            : 'No matching RFIs.',
        onRetry: inspection.catalog.rows.isEmpty ? _refresh : null,
      );
    }
    final Map<RfiListItem, RfiInspectionRow> lookup =
        <RfiListItem, RfiInspectionRow>{};
    final List<RfiListItem> items = <RfiListItem>[];
    for (final RfiInspectionRow row in visible) {
      final RfiListItem item = row.toListItem();
      lookup[item] = row;
      items.add(item);
    }
    return RfiTable(columns: _columns(context, role, lookup), items: items);
  }

  Widget _scrollMessage({
    required String message,
    required VoidCallback? onRetry,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : 0;
        return _FillScroll(
          minHeight: minHeight,
          child: _StatusMessage(message: message, onRetry: onRetry),
        );
      },
    );
  }

  List<RfiTableColumn> _columns(
    BuildContext context,
    RfiUserRole role,
    Map<RfiListItem, RfiInspectionRow> lookup,
  ) {
    return <RfiTableColumn>[
      const RfiTableColumn(
        label: 'RFI Category',
        minWidth: 120,
        read: _category,
      ),
      const RfiTableColumn(label: 'RFI ID', minWidth: 196, read: _rfiId),
      const RfiTableColumn(label: 'Raised Date', minWidth: 124, read: _raised),
      const RfiTableColumn(
        label: 'Scheduled On',
        minWidth: 148,
        read: _scheduled,
      ),
      const RfiTableColumn(
        label: 'Contractor Submitted on',
        minWidth: 176,
        read: _submitted,
      ),
      const RfiTableColumn(
        label: 'RFI Description',
        minWidth: 180,
        read: _description,
      ),
      const RfiTableColumn(
        label: 'Assigned Contractor',
        minWidth: 168,
        read: _contractor,
      ),
      const RfiTableColumn(
        label: "Assigned Employer's Engineer",
        minWidth: 200,
        read: _engineer,
      ),
      const RfiTableColumn(
        label: 'Measurement Type',
        minWidth: 140,
        read: _measurement,
      ),
      const RfiTableColumn(label: 'Inspection Qty', minWidth: 120, read: _qty),
      const RfiTableColumn(
        label: 'Inspection Status',
        minWidth: 160,
        read: _status,
        status: true,
      ),
      RfiTableColumn(
        label: 'Action',
        minWidth: 72,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final RfiInspectionRow? row = lookup[item];
          if (row == null) {
            return const Text('—');
          }
          final String accessType =
              ref
                  .watch(rfiInspectionAccessTypeProvider(row.rfiCategory))
                  .valueOrNull ??
              '';
          final List<RfiInspectionAction> actions = rfiInspectionActions(
            role: rfiInspectionRole(role, accessType),
            row: row,
          );
          if (actions.isEmpty) {
            return const Text('—');
          }
          return Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Actions',
              visualDensity: VisualDensity.compact,
              onPressed: () => _openActions(context, row, actions),
              icon: const Icon(Icons.more_horiz_rounded),
            ),
          );
        },
      ),
    ];
  }

  Future<void> _openActions(
    BuildContext context,
    RfiInspectionRow row,
    List<RfiInspectionAction> actions,
  ) async {
    final RfiInspectionAction? picked =
        await showModalBottomSheet<RfiInspectionAction>(
          context: context,
          showDragHandle: true,
          builder: (BuildContext sheetContext) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final RfiInspectionAction action in actions)
                    ListTile(
                      leading: Icon(_actionIcon(action)),
                      title: Text(action.menuLabel),
                      onTap: () => Navigator.pop(sheetContext, action),
                    ),
                ],
              ),
            );
          },
        );
    if (picked == null || !context.mounted) {
      return;
    }
    switch (picked) {
      case RfiInspectionAction.startOnline:
        await _startInspectionFlow(context, row, offline: false);
      case RfiInspectionAction.startOffline:
        await _startInspectionFlow(context, row, offline: true);
      case RfiInspectionAction.viewDetails:
        await openRfiInspectionViewDetails(
          context: context,
          ref: ref,
          row: row,
        );
      case RfiInspectionAction.submit:
        await _startInspectionFlow(context, row, offline: false);
      case RfiInspectionAction.deleteRfi:
        await _deleteRfi(context, row);
      case RfiInspectionAction.closeRfi:
        await _closeRfi(context, row);
      case RfiInspectionAction.reopenRfi:
        await _reopenRfi(context, row);
      case RfiInspectionAction.uploadAttachments:
        await _uploadAttachment(context, row);
      case RfiInspectionAction.sendForValidation:
        await _sendForValidation(context, row);
      case RfiInspectionAction.changeExecutive:
        await _changeExecutive(context, row);
      default:
        await AppDialog.show(
          context,
          variant: AppDialogVariant.info,
          title: picked.dialogTitle,
          message: '${picked.dialogTitle} will open here.',
        );
    }
  }

  Future<void> _startInspectionFlow(
    BuildContext context,
    RfiInspectionRow row, {
    required bool offline,
  }) async {
    final bool changed = await startRfiInspectionFlow(
      context: context,
      ref: ref,
      row: row,
      offline: offline,
    );
    if (!changed || !context.mounted) {
      return;
    }
    unawaited(
      ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
    );
  }

  Future<void> _changeExecutive(
    BuildContext context,
    RfiInspectionRow row,
  ) async {
    final String rfiId = row.rfiId.trim();
    if (rfiId.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Change Executive',
        message: 'This RFI has no RFI number to assign against.',
      );
      return;
    }
    final String contractId = row.contractId.trim().isNotEmpty
        ? row.contractId.trim()
        : (ref
                  .read(rfiInspectionControllerProvider)
                  .filter
                  .contractId
                  ?.trim() ??
              '');
    if (contractId.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Change Executive',
        message: 'Select a Contract filter first so people can be loaded.',
      );
      return;
    }
    final String category = row.rfiCategory.trim().isEmpty
        ? 'WORK'
        : row.rfiCategory.trim();
    final bool assigned = await showRfiChangeExecutiveDialog(
      context,
      rfiId: rfiId,
      contractId: contractId,
      rfiCategory: category,
    );
    if (!assigned || !context.mounted) {
      return;
    }
    unawaited(
      ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
    );
  }

  Future<void> _uploadAttachment(
    BuildContext context,
    RfiInspectionRow row,
  ) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Upload Attachment',
        message: 'This RFI cannot be updated.',
      );
      return;
    }
    final bool uploaded = await showRfiUploadAttachmentDialog(
      context,
      rfiId: id,
    );
    if (!uploaded || !context.mounted) {
      return;
    }
    unawaited(
      ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
    );
  }

  Future<void> _sendForValidation(
    BuildContext context,
    RfiInspectionRow row,
  ) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Send for Validation',
        message: 'This RFI cannot be sent for validation.',
      );
      return;
    }
    final String contractId = row.contractId.trim().isNotEmpty
        ? row.contractId.trim()
        : (ref
                  .read(rfiInspectionControllerProvider)
                  .filter
                  .contractId
                  ?.trim() ??
              '');
    if (contractId.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Send for Validation',
        message: 'Select a Contract filter first so validators can be loaded.',
      );
      return;
    }
    final String category = row.rfiCategory.trim().isEmpty
        ? 'WORK'
        : row.rfiCategory.trim();
    final bool sent = await showRfiSendForValidationDialog(
      context,
      rfiId: id,
      contractId: contractId,
      rfiCategory: category,
    );
    if (!sent || !context.mounted) {
      return;
    }
    unawaited(
      ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
    );
  }

  /// Same reason dialog and `DELETE /rfi/delete` call as the Work RFI list.
  Future<void> _deleteRfi(BuildContext context, RfiInspectionRow row) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Delete RFI',
        message: 'This RFI cannot be deleted.',
      );
      return;
    }
    final RfiRemoteDataSource source = ref.read(rfiRemoteDataSourceProvider);
    final String? message = await showRfiDeleteDialog(
      context,
      rfiCode: row.rfiId,
      onDelete: (String reason) => source.deleteRfi(id: id, reason: reason),
    );
    if (message == null || !context.mounted) {
      return;
    }
    unawaited(
      ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
    );
    await AppDialog.show(
      context,
      variant: AppDialogVariant.success,
      title: 'Deleted',
      message: message,
    );
  }

  /// Confirm, then `POST /rfi/close/rfi/{id}` (numeric [RfiInspectionRow.id]).
  Future<void> _closeRfi(BuildContext context, RfiInspectionRow row) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Close RFI',
        message: 'This RFI cannot be closed.',
      );
      return;
    }
    if (_closing) {
      return;
    }
    final String code = row.rfiId.trim();
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Close RFI',
      message: code.isEmpty ? 'Close this RFI?' : 'Close RFI $code?',
      primaryLabel: 'Confirm',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    setState(() => _closing = true);
    try {
      final String message = await ref
          .read(rfiRemoteDataSourceProvider)
          .closeRfi(id: id);
      if (!context.mounted) {
        return;
      }
      unawaited(
        ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
      );
      ref.invalidate(rfiDashboardProvider);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Closed',
        message: message,
      );
    } on Object catch (error) {
      if (!context.mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Close failed',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _closing = false);
      }
    }
  }

  /// Confirm, then `POST /rfi/reopen/{id}` (numeric [RfiInspectionRow.id]).
  Future<void> _reopenRfi(BuildContext context, RfiInspectionRow row) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Reopen RFI',
        message: 'This RFI cannot be reopened.',
      );
      return;
    }
    if (_closing) {
      return;
    }
    final String code = row.rfiId.trim();
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Reopen RFI',
      message: code.isEmpty ? 'Reopen this RFI?' : 'Reopen RFI $code?',
      primaryLabel: 'Confirm',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    setState(() => _closing = true);
    try {
      final String message = await ref
          .read(rfiRemoteDataSourceProvider)
          .reopenRfi(id: id);
      if (!context.mounted) {
        return;
      }
      unawaited(
        ref.read(rfiInspectionControllerProvider.notifier).refreshDetails(),
      );
      ref.invalidate(rfiDashboardProvider);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Reopened',
        message: message,
      );
    } on Object catch (error) {
      if (!context.mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Reopen failed',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error.toString(),
      );
    } finally {
      if (mounted) {
        setState(() => _closing = false);
      }
    }
  }
}

bool _matches(RfiInspectionRow row, String query) {
  final String needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return true;
  }
  final List<String> parts = <String>[
    row.id?.toString() ?? '',
    row.rfiId,
    row.projectName,
    row.description,
    row.contractor,
    row.status,
    row.statusLabel,
  ];
  return parts.any((String part) => part.toLowerCase().contains(needle));
}

String _countLabel(int count) {
  if (count == 1) {
    return '1 record total';
  }
  return '$count records total';
}

String _category(RfiListItem item) => item.rfiCategory;

String _rfiId(RfiListItem item) => item.rfiId;

String _raised(RfiListItem item) => item.dateOfSubmission;

String _scheduled(RfiListItem item) => item.scheduledText;

String _submitted(RfiListItem item) => item.contractorSubmittedOn;

String _description(RfiListItem item) => item.rfiDescription;

String _contractor(RfiListItem item) => item.nameOfRepresentative;

String _engineer(RfiListItem item) => item.assignedPersonClient;

String _measurement(RfiListItem item) => item.measurementType;

String _qty(RfiListItem item) => item.inspectionQty;

String _status(RfiListItem item) => item.statusLabel;

String _blank(RfiListItem item) => '';

IconData _actionIcon(RfiInspectionAction action) {
  return switch (action) {
    RfiInspectionAction.startOnline => Icons.online_prediction,
    RfiInspectionAction.startOffline => Icons.offline_pin_outlined,
    RfiInspectionAction.viewDetails => Icons.visibility_outlined,
    RfiInspectionAction.uploadAttachments => Icons.attach_file_rounded,
    RfiInspectionAction.uploadTestResults => Icons.biotech_rounded,
    RfiInspectionAction.submit => Icons.check_circle_outline_rounded,
    RfiInspectionAction.sendForValidation => Icons.send_rounded,
    RfiInspectionAction.closeRfi => Icons.lock_outline_rounded,
    RfiInspectionAction.reopenRfi => Icons.lock_open_rounded,
    RfiInspectionAction.deleteRfi => Icons.delete_outline,
    RfiInspectionAction.changeExecutive => Icons.person_search_outlined,
  };
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.state,
    required this.enabled,
    required this.onClearFilters,
    required this.onSubmit,
    required this.submitting,
  });

  static const bool _showSubmit15 = false;

  final RfiInspectionState state;
  final bool enabled;
  final VoidCallback onClearFilters;
  final VoidCallback onSubmit;
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    final RfiInspectionFilter filter = state.filter;
    final bool categoryChosen =
        filter.rfiCategory != null && filter.rfiCategory!.trim().isNotEmpty;
    final List<Widget> chips = <Widget>[
      RfiFilterField(
        label: 'RFI Category',
        value: _label(state.catalog.categories, filter.rfiCategory),
        options: state.catalog.categories,
        selectedId: filter.rfiCategory,
        onClear: filter.rfiCategory == null
            ? null
            : () => _notifier(context).selectCategory(null),
        onPick: (RfiFilterOption option) =>
            _notifier(context).selectCategory(option.id),
      ),
      RfiFilterField(
        label: 'Project',
        value: _label(state.catalog.projects, filter.projectId),
        options: state.catalog.projects,
        selectedId: filter.projectId,
        onClear: filter.projectId == null
            ? null
            : () => _notifier(context).selectProject(null),
        onPick: (RfiFilterOption option) =>
            _notifier(context).selectProject(option.id),
      ),
      RfiFilterField(
        label: 'Contract',
        value: _label(state.catalog.contracts, filter.contractId),
        options: state.catalog.contracts,
        selectedId: filter.contractId,
        onClear: filter.contractId == null
            ? null
            : () => _notifier(context).selectContract(null),
        onPick: (RfiFilterOption option) =>
            _notifier(context).selectContract(option.id),
      ),
      if (categoryChosen && state.catalog.structureTypes.isNotEmpty)
        RfiFilterField(
          label: 'Structure Type',
          value: _label(state.catalog.structureTypes, filter.structureType),
          options: state.catalog.structureTypes,
          selectedId: filter.structureType,
          onClear: filter.structureType == null
              ? null
              : () => _notifier(context).selectStructureType(null),
          onPick: (RfiFilterOption option) =>
              _notifier(context).selectStructureType(option.id),
        ),
      if (categoryChosen && state.catalog.structures.isNotEmpty)
        RfiFilterField(
          label: 'Structure',
          value: _label(
            state.catalog.structures,
            filter.structureId?.toString(),
          ),
          options: state.catalog.structures,
          selectedId: filter.structureId?.toString(),
          onClear: filter.structureId == null
              ? null
              : () => _notifier(context).selectStructure(null),
          onPick: (RfiFilterOption option) =>
              _notifier(context).selectStructure(option.numberId),
        ),
      if (categoryChosen && state.catalog.items.isNotEmpty)
        RfiFilterField(
          label: 'Item',
          value: _label(state.catalog.items, filter.itemId?.toString()),
          options: state.catalog.items,
          selectedId: filter.itemId?.toString(),
          onClear: filter.itemId == null
              ? null
              : () => _notifier(context).selectItem(null),
          onPick: (RfiFilterOption option) =>
              _notifier(context).selectItem(option.numberId),
        ),
      if (categoryChosen && state.catalog.materials.isNotEmpty)
        RfiFilterField(
          label: 'Material',
          value: _label(state.catalog.materials, filter.materialId?.toString()),
          options: state.catalog.materials,
          selectedId: filter.materialId?.toString(),
          onClear: filter.materialId == null
              ? null
              : () => _notifier(context).selectMaterial(null),
          onPick: (RfiFilterOption option) =>
              _notifier(context).selectMaterial(option.numberId),
        ),
      if (categoryChosen && state.catalog.qualitySafety.isNotEmpty)
        RfiFilterField(
          label: 'Quality/Safety',
          value: _label(
            state.catalog.qualitySafety,
            filter.qualityOrSafetyId?.toString(),
          ),
          options: state.catalog.qualitySafety,
          selectedId: filter.qualityOrSafetyId?.toString(),
          onClear: filter.qualityOrSafetyId == null
              ? null
              : () => _notifier(context).selectQuality(null),
          onPick: (RfiFilterOption option) =>
              _notifier(context).selectQuality(option.numberId),
        ),
    ];
    return RfiFilterGrid(
      children: <Widget>[
        for (final Widget chip in chips)
          IgnorePointer(
            ignoring: !enabled,
            child: Opacity(opacity: enabled ? 1 : 0.6, child: chip),
          ),
        RfiFilterClearButton(onPressed: enabled ? onClearFilters : null),
        // Temporarily hidden — set _showSubmit15 to true to restore.
        if (_showSubmit15)
          FilledButton(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.standard,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: const Size(0, AppTheme.fieldHeight),
              maximumSize: const Size(double.infinity, AppTheme.fieldHeight),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: AppTheme.railwayRed,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppTheme.railwayRed,
              disabledForegroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppTheme.cardRadius),
                ),
              ),
            ),
            onPressed: submitting ? null : onSubmit,
            child: Text(
              submitting ? 'Sending' : 'Submit 15',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

String? _label(List<RfiFilterOption> options, String? id) {
  if (id == null) {
    return null;
  }
  for (final RfiFilterOption option in options) {
    if (option.id == id) {
      return option.label;
    }
  }
  return id;
}

RfiInspectionController _notifier(BuildContext context) {
  return ProviderScope.containerOf(
    context,
  ).read(rfiInspectionControllerProvider.notifier);
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

class _FillScroll extends StatelessWidget {
  const _FillScroll({required this.child, required this.minHeight});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : minHeight;
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(overscroll: false, physics: const ClampingScrollPhysics()),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: SizedBox(height: math.max(height, minHeight), child: child),
          ),
        );
      },
    );
  }
}

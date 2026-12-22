import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_filter_section.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_log_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/rfi_log_print.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_log_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_dashboard_card.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_dashboard_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_log_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_log_filter_bar.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_log_preview_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_log_table.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_upload_attachment_dialog.dart';

class RfiLogView extends ConsumerStatefulWidget {
  const RfiLogView({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  ConsumerState<RfiLogView> createState() => _RfiLogViewState();
}

class _RfiLogViewState extends ConsumerState<RfiLogView> {
  final TextEditingController _search = TextEditingController();
  RfiLogRow? _downloadingRow;
  bool _canReopenAccess = false;
  bool _acting = false;
  int _pageSize = TablePage.defaultPageSize;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadReopenAccess);
  }

  Future<void> _loadReopenAccess() async {
    final bool canReopen = await ref
        .read(rfiRemoteDataSourceProvider)
        .fetchCanReopen();
    if (!mounted) {
      return;
    }
    setState(() => _canReopenAccess = canReopen);
  }

  RfiUserRole get _role {
    return RfiUserRoleResolver.fromSession(
      ref.read(authControllerProvider).valueOrNull,
    );
  }

  List<RfiLogRowAction> _actionsFor(RfiLogRow row) {
    return rfiLogRowActions(
      role: _role,
      status: row.status,
      canReopenAccess: _canReopenAccess,
      rfiCategory: row.rfiCategory,
      isRfiRequired: row.isRfiRequired,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(rfiLogControllerProvider.notifier).load();
  }

  Future<void> _preview(RfiLogRow row) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Preview unavailable',
        message: 'This RFI does not have a report id.',
      );
      return;
    }
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (BuildContext context) => RfiLogPreviewDialog(
        id: id,
        longRfiId: row.reportRfiId,
        validationId: row.validationId,
      ),
    );
  }

  Future<void> _download(RfiLogRow row) async {
    if (_downloadingRow != null) {
      return;
    }
    if (!row.canDownload) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Download unavailable',
        message: 'The download is not available yet.',
      );
      return;
    }
    setState(() => _downloadingRow = row);
    try {
      final bytes = await ref
          .read(rfiLogRemoteDataSourceProvider)
          .downloadPdf(rfiId: row.rfiId, txnId: row.txnId);
      if (!mounted) {
        return;
      }
      await shareRfiLogFile(
        bytes: bytes,
        fileName: '${row.rfiId}.pdf',
        sharePositionOrigin: _shareOrigin(context),
      );
    } on Object {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Download unavailable',
        message: 'The download is not available yet.',
      );
    } finally {
      if (mounted) {
        setState(() => _downloadingRow = null);
      }
    }
  }

  Future<void> _onAction(RfiLogRow row) async {
    final List<RfiLogRowAction> actions = _actionsFor(row);
    if (actions.isEmpty) {
      return;
    }
    final RfiLogRowAction? picked = await showModalBottomSheet<RfiLogRowAction>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final RfiLogRowAction action in actions)
                ListTile(
                  leading: Icon(
                    action == RfiLogRowAction.reopenRfi
                        ? Icons.lock_open_rounded
                        : Icons.attach_file_rounded,
                  ),
                  title: Text(action.menuLabel),
                  onTap: () => Navigator.pop(sheetContext, action),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) {
      return;
    }
    switch (picked) {
      case RfiLogRowAction.reopenRfi:
        await _reopen(row);
      case RfiLogRowAction.uploadAttachments:
        await _uploadAttachments(row);
    }
  }

  Future<void> _reopen(RfiLogRow row) async {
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
    if (_acting) {
      return;
    }
    final String code = row.rfiId.trim();
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Reopen RFI',
      message: code.isEmpty ? 'Reopen this RFI?' : 'Reopen RFI $code?',
      primaryLabel: 'Confirm',
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _acting = true);
    try {
      final String message = await ref
          .read(rfiRemoteDataSourceProvider)
          .reopenRfi(id: id);
      if (!mounted) {
        return;
      }
      await _refresh();
      if (!mounted) {
        return;
      }
      ref.invalidate(rfiDashboardProvider);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Reopened',
        message: message,
      );
    } on Object catch (error) {
      if (!mounted) {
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
        setState(() => _acting = false);
      }
    }
  }

  Future<void> _uploadAttachments(RfiLogRow row) async {
    final int? id = row.id;
    if (id == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Upload Attachments',
        message: 'This RFI cannot be updated.',
      );
      return;
    }
    final bool uploaded = await showRfiUploadAttachmentDialog(
      context,
      rfiId: id,
    );
    if (!uploaded || !mounted) {
      return;
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authControllerProvider);
    final RfiLogState log = ref.watch(rfiLogControllerProvider);
    final RfiLogController controller = ref.read(
      rfiLogControllerProvider.notifier,
    );
    final List<RfiLogRow> visible = log.rows
        .where((RfiLogRow row) => _matches(row, _search.text))
        .toList(growable: false);
    final bool hasError = log.error != null;
    final bool showSearch = !hasError;
    final TablePage<RfiLogRow> tablePage = TablePage.slice(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.showTitle)
                  Text(
                    'RFI Log',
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
                    log.filter.rfiCategory,
                    log.filter.projectId,
                    log.filter.contractId,
                    log.filter.structureType,
                    log.filter.structureId?.toString(),
                    log.filter.itemId?.toString(),
                    log.filter.materialId?.toString(),
                    log.filter.qualityOrSafetyId?.toString(),
                  ]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      RfiLogFilterBar(
                        filter: log.filter,
                        catalog: log.catalog,
                        enabled: !log.loading && _downloadingRow == null,
                        onClear: controller.clearFilters,
                        onCategory: controller.selectCategory,
                        onProject: controller.selectProject,
                        onContract: controller.selectContract,
                        onStructureType: controller.selectStructureType,
                        onStructure: controller.selectStructure,
                        onItem: controller.selectItem,
                        onMaterial: controller.selectMaterial,
                        onQuality: controller.selectQuality,
                      ),
                      if (rfiDashboardStatusCaption(log.filter.filterStatus)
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

  Widget _body(RfiLogState log, List<RfiLogRow> visible) {
    if (log.error != null && log.rows.isEmpty) {
      return _scrollMessage(
        message: log.error is DioException
            ? userFriendlyErrorMessage(log.error! as DioException)
            : log.error.toString(),
        onRetry: _refresh,
      );
    }
    if (log.loading && log.rows.isEmpty) {
      return const _FillScroll(minHeight: 240, child: SizedBox.shrink());
    }
    if (log.error != null) {
      return _scrollMessage(
        message: log.error is DioException
            ? userFriendlyErrorMessage(log.error! as DioException)
            : log.error.toString(),
        onRetry: _refresh,
      );
    }
    if (visible.isEmpty) {
      return _scrollMessage(
        message: log.rows.isEmpty ? 'No RFI logs found.' : 'No matching RFIs.',
        onRetry: log.rows.isEmpty ? _refresh : null,
      );
    }
    return RfiLogTable(
      rows: visible,
      onPreview: _preview,
      onDownload: _download,
      onAction: _onAction,
      actionsFor: _actionsFor,
      downloadingRow: _downloadingRow,
    );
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
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(message, textAlign: TextAlign.center),
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: onRetry,
                      child: const Text('Retry'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

bool _matches(RfiLogRow row, String query) {
  final String needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return true;
  }
  final List<String> parts = <String>[
    row.rfiCategory,
    row.rfiId,
    row.dateRaised,
    row.structure,
    row.rfiDescription,
    row.nameOfRepresentative,
    row.person,
    row.conRespondedDate,
    row.enggRespondedDate,
    row.status,
    row.statusLabel,
    row.notes,
    row.contract,
    row.project,
  ];
  return parts.any((String part) => part.toLowerCase().contains(needle));
}

String _countLabel(int count) {
  if (count == 1) {
    return '1 record total';
  }
  return '$count records total';
}

Rect _shareOrigin(BuildContext context) {
  final RenderObject? object = context.findRenderObject();
  if (object is RenderBox && object.hasSize) {
    return object.localToGlobal(Offset.zero) & object.size;
  }
  final Size size = MediaQuery.sizeOf(context);
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 2,
    height: 2,
  );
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

import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config_controller.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_as_of.dart';
import 'package:swr_pmis_mobile/src/core/paging/table_page.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_filter_section.dart';
import 'package:swr_pmis_mobile/src/core/widgets/paged_table_column.dart';
import 'package:swr_pmis_mobile/src/core/widgets/table_pagination_footer.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_log_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_validation_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/rfi_validation_report_download.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_validation_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_clear_button.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_field.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_table.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_validation_preview_page.dart';

class RfiValidationView extends ConsumerStatefulWidget {
  const RfiValidationView({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  ConsumerState<RfiValidationView> createState() => _RfiValidationViewState();
}

class _RfiValidationViewState extends ConsumerState<RfiValidationView> {
  final TextEditingController _search = TextEditingController();
  final Map<String, String> _remarks = <String, String>{};
  final Map<String, List<String>> _photos = <String, List<String>>{};
  final Map<String, String> _draftState = <String, String>{};
  final Map<String, String> _comments = <String, String>{};
  int _draftGeneration = -1;
  bool _busy = false;
  String? _busyAction;
  String? _downloadingRfiId;
  int _pageSize = TablePage.compactDefaultPageSize;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadDraftMarks);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _syncDrafts(int generation, List<RfiValidationRow> rows) {
    if (_draftGeneration == generation) {
      return;
    }
    _draftGeneration = generation;
    _remarks.clear();
    _comments.clear();
    for (int i = 0; i < rows.length; i++) {
      final RfiValidationRow row = rows[i];
      final String rowKey = rfiValidationRowKey(row, i);
      _remarks[rowKey] = rfiValidationSelectedRemark(row.remarks);
      _comments[rowKey] = clampRfiValidationComment(row.comment);
    }
  }

  Future<void> _refresh() {
    return ref.read(rfiValidationControllerProvider.notifier).load();
  }

  Future<void> _preview(RfiValidationRow row) async {
    final String? longRfiId = row.longRfiId?.trim();
    if (longRfiId == null || longRfiId.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Preview',
        message: 'This RFI does not have a report id yet.',
      );
      return;
    }
    await RfiValidationPreviewPage.open(
      context,
      longRfiId: longRfiId,
      stringRfiId: row.stringRfiId,
    );
  }

  Future<void> _download(RfiValidationRow row) async {
    final String? longRfiId = row.longRfiId?.trim();
    if (longRfiId == null || longRfiId.isEmpty || _downloadingRfiId != null) {
      if (longRfiId == null || longRfiId.isEmpty) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.info,
          title: 'Download',
          message: 'This RFI does not have a report id yet.',
        );
      }
      return;
    }
    setState(() => _downloadingRfiId = longRfiId);
    try {
      final Size size = MediaQuery.sizeOf(context);
      await downloadRfiValidationReportPdf(
        validationSource: ref.read(rfiValidationRemoteDataSourceProvider),
        logSource: ref.read(rfiLogRemoteDataSourceProvider),
        baseUrl: ref.read(appConfigProvider).baseUrl,
        longRfiId: longRfiId,
        sharePositionOrigin: Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 2,
          height: 2,
        ),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Download failed',
        message: validationFailureMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() => _downloadingRfiId = null);
      }
    }
  }

  Future<void> _loadDraftMarks() async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      return;
    }
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final List<Draft> drafts = await store.openDrafts(userId);
    if (!mounted) {
      return;
    }
    setState(() {
      _draftState
        ..clear()
        ..addEntries(
          drafts
              .where((Draft row) => row.module == OfflineModules.draftValidation)
              .map(
                (Draft row) => MapEntry<String, String>(row.serverRfiId, row.state),
              ),
        );
    });
  }

  Future<void> _addPhoto(String rowKey) async {
    final XFile? shot = await ImagePicker().pickImage(source: ImageSource.camera);
    if (shot == null || !mounted) {
      return;
    }
    setState(() {
      _photos.putIfAbsent(rowKey, () => <String>[]).add(shot.path);
    });
  }

  Future<void> _saveValidationDraft(
    RfiValidationRow row,
    Map<String, String> fields, {
    List<String> photos = const <String>[],
    String state = 'draft',
    String? message,
  }) async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    final String serverRfiId = row.longRfiId ?? '';
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final Draft? existing = await store.openDraft(
      userId: userId,
      module: OfflineModules.draftValidation,
      serverRfiId: serverRfiId,
    );
    final String clientUuid = existing?.clientUuid ?? const Uuid().v4();
    final List<String> stored = <String>[];
    if (existing != null) {
      final Object? previous = jsonDecode(existing.payloadJson);
      if (previous is Map && previous['photos'] is List) {
        for (final dynamic path in previous['photos'] as List<dynamic>) {
          stored.add('$path');
        }
      }
    }
    final List<String> fresh = <String>[];
    for (final String path in photos) {
      final String copied = await store.copyIntoDraft(
        draftId: clientUuid,
        sourcePath: path,
        kind: 'photo',
      );
      if (stored.contains(copied)) {
        continue;
      }
      stored.add(copied);
      fresh.add(copied);
    }
    await store.upsertDraft(
      clientUuid: clientUuid,
      userId: userId,
      module: OfflineModules.draftValidation,
      serverRfiId: serverRfiId,
      expectedStatus: row.status,
      payloadJson: jsonEncode(<String, dynamic>{
        'fields': fields,
        'photos': stored,
        'expectedStatus': row.status,
      }),
      state: state,
      serverMessage: message,
    );
    for (final String path in fresh) {
      await store.addFile(
        draftId: clientUuid,
        localPath: path,
        fileName: path.split('/').last,
        kind: 'photo',
      );
    }
    ref.read(draftsRevisionProvider.notifier).state++;
  }

  Future<void> _markValidationSynced(RfiValidationRow row, String message) async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    final String serverRfiId = row.longRfiId ?? '';
    if (userId.isEmpty || serverRfiId.isEmpty) {
      return;
    }
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final Draft? existing = await store.openDraft(
      userId: userId,
      module: OfflineModules.draftValidation,
      serverRfiId: serverRfiId,
    );
    if (existing == null) {
      return;
    }
    await store.upsertDraft(
      clientUuid: existing.clientUuid,
      userId: existing.userId,
      module: existing.module,
      serverRfiId: existing.serverRfiId,
      payloadJson: existing.payloadJson,
      state: 'synced',
      expectedStatus: existing.expectedStatus,
      serverMessage: message,
      syncedAt: DateTime.now(),
      serverId: serverRfiId,
    );
    ref.read(draftsRevisionProvider.notifier).state++;
  }

  Future<void> _decide(
    RfiValidationRow row,
    String rowKey,
    RfiValidationDecision decision,
  ) async {
    if (_busy) {
      return;
    }
    final bool canDecide = rfiValidationCanDecide(
      isValidator: ref.read(rfiValidationControllerProvider).catalog.isValidator,
      status: row.status,
    );
    if (!canDecide) {
      return;
    }
    final String remarks =
        _remarks[rowKey] ?? rfiValidationSelectedRemark(row.remarks);
    final String comment =
        _comments[rowKey] ?? clampRfiValidationComment(row.comment);
    if (!rfiValidationRemarkChosen(remarks)) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Remarks required',
        message: 'Select remarks before you continue.',
      );
      return;
    }
    final Map<String, String>? fields = rfiValidationFormFields(
      row: row,
      remarks: remarks,
      comment: comment,
      decision: decision,
    );
    if (fields == null || !mounted) {
      return;
    }
    final bool offline = ref.read(offlineModeProvider);
    final bool confirmed = await AppDialog.confirm(
      context,
      title: offline ? 'Save draft' : decision.label,
      message: offline
          ? 'Save this decision on the phone? It is not validated until Sync to System.'
          : switch (decision) {
              RfiValidationDecision.approve => 'Approve this RFI?',
              RfiValidationDecision.reject => 'Reject this RFI?',
              RfiValidationDecision.rectify =>
                'Send this RFI back for clarification?',
            },
      primaryLabel: decision.label,
      destructive: decision == RfiValidationDecision.reject,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() {
      _busy = true;
      _busyAction = '$rowKey|${decision.name}';
    });
    try {
      if (ref.read(offlineModeProvider)) {
        await _saveValidationDraft(row, fields, photos: _photos[rowKey] ?? const <String>[]);
        if (!mounted) {
          return;
        }
        await AppDialog.show(
          context,
          variant: AppDialogVariant.success,
          title: 'Draft',
          message: 'Saved on this phone. This RFI is not validated yet.',
        );
        await _loadDraftMarks();
        return;
      }
      final String message = await ref
          .read(rfiValidationControllerProvider.notifier)
          .submit(fields);
      await _markValidationSynced(row, message);
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Saved',
        message: message,
      );
      if (!mounted) {
        return;
      }
      await ref.read(rfiValidationControllerProvider.notifier).load();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Validation failed',
        message: validationFailureMessage(error),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyAction = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final RfiValidationState validation = ref.watch(
      rfiValidationControllerProvider,
    );
    _syncDrafts(validation.generation, validation.catalog.rows);
    final List<RfiValidationRow> loaded = validation.catalog.rows;
    final List<_VisibleRow> visible = <_VisibleRow>[];
    for (int i = 0; i < loaded.length; i++) {
      final RfiValidationRow row = loaded[i];
      final String rowKey = rfiValidationRowKey(row, i);
      if (!_matches(row, rowKey, _search.text)) {
        continue;
      }
      visible.add(
        _VisibleRow(row: row, rowKey: rowKey, item: row.toListItem()),
      );
    }
    final bool hasError = validation.error != null;
    final bool showSearch = !hasError;
    final TablePage<_VisibleRow> tablePage = TablePage.slice(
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
        validation.error == null &&
        !(validation.loading && validation.catalog.rows.isEmpty);

    return PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: validation.loading),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const OfflineAsOfLine(module: 'rfi_validation'),
                if (widget.showTitle)
                  Text(
                    'RFI VALIDATION',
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
                    validation.filter.rfiCategory,
                    validation.filter.projectId,
                    validation.filter.contractId,
                  ]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _FilterBar(
                        state: validation,
                        enabled: !validation.loading && !_busy,
                        onClearFilters: () => ref
                            .read(rfiValidationControllerProvider.notifier)
                            .clearFilters(),
                        onCategory: (String? value) => ref
                            .read(rfiValidationControllerProvider.notifier)
                            .selectCategory(value),
                        onProject: (String? value) => ref
                            .read(rfiValidationControllerProvider.notifier)
                            .selectProject(value),
                        onContract: (String? value) => ref
                            .read(rfiValidationControllerProvider.notifier)
                            .selectContract(value),
                      ),
                      if (showSearch) ...<Widget>[
                        const SizedBox(height: 12),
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _body(context, validation, tablePage.items),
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
    RfiValidationState validation,
    List<_VisibleRow> visible,
  ) {
    if (validation.error != null && validation.catalog.rows.isEmpty) {
      return _scrollMessage(
        message: validationFailureMessage(validation.error!),
        onRetry: _refresh,
      );
    }
    if (validation.loading && validation.catalog.rows.isEmpty) {
      return const _FillScroll(minHeight: 240, child: SizedBox.shrink());
    }
    if (validation.error != null) {
      return _scrollMessage(
        message: validationFailureMessage(validation.error!),
        onRetry: _refresh,
      );
    }
    if (visible.isEmpty) {
      return _scrollMessage(
        message: validation.catalog.rows.isEmpty
            ? 'No validations found.'
            : 'No matching validations.',
        onRetry: validation.catalog.rows.isEmpty ? _refresh : null,
      );
    }
    final Map<RfiListItem, _VisibleRow> lookup = <RfiListItem, _VisibleRow>{
      for (final _VisibleRow entry in visible) entry.item: entry,
    };
    return RfiTable(
      columns: _columns(
        validation.generation,
        validation.catalog.isValidator,
        lookup,
      ),
      items: visible
          .map((_VisibleRow entry) => entry.item)
          .toList(growable: false),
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
          child: _StatusMessage(message: message, onRetry: onRetry),
        );
      },
    );
  }

  List<RfiTableColumn> _columns(
    int generation,
    bool isValidator,
    Map<RfiListItem, _VisibleRow> lookup,
  ) {
    return <RfiTableColumn>[
      const RfiTableColumn(
        label: 'Rfi Category',
        minWidth: 120,
        read: _category,
      ),
      const RfiTableColumn(label: 'RFI ID', minWidth: 168, read: _rfiId),
      RfiTableColumn(
        label: 'Preview',
        minWidth: 76,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final _VisibleRow? entry = lookup[item];
          if (entry == null) {
            return const Text('—');
          }
          final bool enabled =
              (entry.row.longRfiId?.trim().isNotEmpty ?? false) && !_busy;
          return _iconButton(
            tooltip: 'Preview',
            icon: Icons.visibility_outlined,
            color: const Color(0xFF2563EB),
            onPressed: enabled ? () => _preview(entry.row) : null,
          );
        },
      ),
      RfiTableColumn(
        label: 'Download',
        minWidth: 88,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final _VisibleRow? entry = lookup[item];
          if (entry == null) {
            return const Text('—');
          }
          final String? longRfiId = entry.row.longRfiId?.trim();
          final bool downloading = longRfiId != null &&
              longRfiId.isNotEmpty &&
              _downloadingRfiId == longRfiId;
          final bool enabled =
              longRfiId != null &&
              longRfiId.isNotEmpty &&
              _downloadingRfiId == null &&
              !_busy;
          if (downloading) {
            return const SizedBox(
              width: 36,
              height: 36,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          return _iconButton(
            tooltip: 'Download',
            icon: Icons.download_rounded,
            color: const Color(0xFF14B8A6),
            onPressed: enabled ? () => _download(entry.row) : null,
          );
        },
      ),
      RfiTableColumn(
        label: 'Remarks',
        minWidth: 148,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final _VisibleRow? entry = lookup[item];
          if (entry == null) {
            return const Text('—');
          }
          final bool canDecide = rfiValidationCanDecide(
            isValidator: isValidator,
            status: entry.row.status,
          );
          if (!canDecide) {
            return _PendingOrValueText(
              value: entry.row.remarks,
              pendingStyle: true,
            );
          }
          final String selected =
              _remarks[entry.rowKey] ?? rfiValidationRemarkPlaceholder;
          final bool dark = Theme.of(context).brightness == Brightness.dark;
          return DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF122844) : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppPalette.of(context).borderSubtle),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  isDense: true,
                  value: rfiValidationRemarkOptions.contains(selected)
                      ? selected
                      : rfiValidationRemarkPlaceholder,
                  items: <DropdownMenuItem<String>>[
                    for (final String option in rfiValidationRemarkOptions)
                      DropdownMenuItem<String>(
                        value: option,
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (String? value) {
                          if (value == null) {
                            return;
                          }
                          setState(() => _remarks[entry.rowKey] = value);
                        },
                ),
              ),
            ),
          );
        },
      ),
      RfiTableColumn(
        label: 'Comments',
        minWidth: 220,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final _VisibleRow? entry = lookup[item];
          if (entry == null) {
            return const Text('—');
          }
          final bool canDecide = rfiValidationCanDecide(
            isValidator: isValidator,
            status: entry.row.status,
          );
          if (!canDecide) {
            return _PendingOrValueText(
              value: entry.row.comment,
              pendingStyle: true,
            );
          }
          return _CommentBox(
            fieldKey: '$generation|${entry.rowKey}',
            initial: _comments[entry.rowKey] ?? '',
            onChanged: (String value) => _comments[entry.rowKey] = value,
          );
        },
      ),
      RfiTableColumn(
        label: 'Action',
        minWidth: 208,
        read: _blank,
        buildCell: (BuildContext context, RfiListItem item) {
          final _VisibleRow? entry = lookup[item];
          if (entry == null) {
            return const Text('—');
          }
          final String? statusText = rfiValidationStatusText(entry.row.status);
          if (statusText != null) {
            return Text(
              statusText,
              style: TextStyle(
                color: _outcomeColor(
                  context,
                  rfiValidationOutcome(entry.row.status),
                ),
                fontWeight: FontWeight.w800,
                fontSize: 12,
                height: 1.25,
              ),
            );
          }
          final bool canDecide = rfiValidationCanDecide(
            isValidator: isValidator,
            status: entry.row.status,
          );
          if (!canDecide) {
            return const _PendingOrValueText(
              value: null,
              pendingStyle: true,
            );
          }
          final bool enabled = !_busy;
          final String? local = _draftState[entry.row.longRfiId ?? ''];
          return Wrap(
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              if (local != null)
                Text(
                  local == 'failed' ? 'Failed' : 'Draft',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              if (ref.watch(offlineModeProvider))
                IconButton(
                  tooltip: 'Photo',
                  visualDensity: VisualDensity.compact,
                  onPressed: enabled
                      ? () => _addPhoto(entry.rowKey)
                      : null,
                  icon: Badge(
                    isLabelVisible: (_photos[entry.rowKey] ?? const <String>[]).isNotEmpty,
                    label: Text('${(_photos[entry.rowKey] ?? const <String>[]).length}'),
                    child: const Icon(Icons.photo_camera_outlined, size: 18),
                  ),
                ),
              for (final RfiValidationDecision decision
                  in rfiValidationDecisions(entry.row.status))
                _ActionButton(
                  label: decision.label,
                  color: _decisionColor(context, decision),
                  busy: _busyAction == '${entry.rowKey}|${decision.name}',
                  onPressed: enabled
                      ? () => _decide(entry.row, entry.rowKey, decision)
                      : null,
                ),
            ],
          );
        },
      ),
    ];
  }

  bool _matches(RfiValidationRow row, String rowKey, String query) {
    final String needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return true;
    }
    final String remarks = _remarks[rowKey] ?? '';
    final String comment = _comments[rowKey] ?? row.comment ?? '';
    final List<String> parts = <String>[
      row.rfiCategory ?? '',
      row.stringRfiId ?? '',
      remarks == rfiValidationRemarkPlaceholder ? '' : remarks,
      comment,
      row.status ?? '',
      rfiValidationStatusText(row.status) ?? '',
    ];
    return parts.any((String part) => part.toLowerCase().contains(needle));
  }
}

class _VisibleRow {
  const _VisibleRow({
    required this.row,
    required this.rowKey,
    required this.item,
  });

  final RfiValidationRow row;
  final String rowKey;
  final RfiListItem item;
}

class _PendingOrValueText extends StatelessWidget {
  const _PendingOrValueText({
    required this.value,
    required this.pendingStyle,
  });

  final String? value;
  final bool pendingStyle;

  @override
  Widget build(BuildContext context) {
    final String text = rfiValidationPendingOrValue(value);
    final bool pending = text == rfiValidationPendingLabel;
    final Color color = pending && pendingStyle
        ? AppPalette.of(context).mutedText
        : (Theme.of(context).textTheme.bodyMedium?.color ??
              AppPalette.of(context).mutedText);
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 12,
        fontWeight: pending ? FontWeight.w500 : FontWeight.w600,
        fontStyle: pending ? FontStyle.italic : FontStyle.normal,
        height: 1.25,
      ),
    );
  }
}

class _CommentBox extends StatefulWidget {
  const _CommentBox({
    required this.fieldKey,
    required this.initial,
    required this.onChanged,
  });

  final String fieldKey;
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_CommentBox> createState() => _CommentBoxState();
}

class _CommentBoxState extends State<_CommentBox> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void didUpdateWidget(covariant _CommentBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fieldKey != oldWidget.fieldKey &&
        _controller.text != widget.initial) {
      _controller.value = TextEditingValue(
        text: widget.initial,
        selection: TextSelection.collapsed(offset: widget.initial.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      minLines: 2,
      maxLines: 4,
      maxLength: rfiValidationCommentMaxLength,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Enter your comment',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        counterStyle: TextStyle(
          fontSize: 10,
          color: AppPalette.of(context).mutedText,
        ),
      ),
      buildCounter:
          (
            BuildContext context, {
            required int currentLength,
            required bool isFocused,
            required int? maxLength,
          }) {
            return Text(
              '$currentLength/${maxLength ?? rfiValidationCommentMaxLength}',
              style: TextStyle(
                fontSize: 10,
                color: AppPalette.of(context).mutedText,
              ),
            );
          },
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onPressed,
    required this.busy,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(0, 28),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onPressed: onPressed,
      child: busy
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.state,
    required this.enabled,
    required this.onClearFilters,
    required this.onCategory,
    required this.onProject,
    required this.onContract,
  });

  final RfiValidationState state;
  final bool enabled;
  final VoidCallback onClearFilters;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String?> onProject;
  final ValueChanged<String?> onContract;

  @override
  Widget build(BuildContext context) {
    final RfiValidationFilter filter = state.filter;
    final List<Widget> chips = <Widget>[
      RfiFilterField(
        label: 'RFI Category',
        value: _label(state.catalog.categories, filter.rfiCategory),
        options: state.catalog.categories,
        selectedId: _selected(filter.rfiCategory),
        onClear: filter.rfiCategory.isEmpty ? null : () => onCategory(null),
        onPick: (RfiFilterOption option) => onCategory(option.id),
      ),
      RfiFilterField(
        label: 'Project',
        value: _label(state.catalog.projects, filter.projectId),
        options: state.catalog.projects,
        selectedId: _selected(filter.projectId),
        onClear: filter.projectId.isEmpty ? null : () => onProject(null),
        onPick: (RfiFilterOption option) => onProject(option.id),
      ),
      RfiFilterField(
        label: 'Contract',
        value: _label(state.catalog.contracts, filter.contractId),
        options: state.catalog.contracts,
        selectedId: _selected(filter.contractId),
        onClear: filter.contractId.isEmpty ? null : () => onContract(null),
        onPick: (RfiFilterOption option) => onContract(option.id),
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
      ],
    );
  }
}

String? _selected(String value) {
  if (value.isEmpty) {
    return null;
  }
  return value;
}

String? _label(List<RfiFilterOption> options, String id) {
  if (id.isEmpty) {
    return null;
  }
  for (final RfiFilterOption option in options) {
    if (option.id == id) {
      return option.label;
    }
  }
  return id;
}

String _category(RfiListItem item) => item.rfiCategory;

String _rfiId(RfiListItem item) => item.rfiId;

String _blank(RfiListItem item) => '';

Widget _iconButton({
  required String tooltip,
  required IconData icon,
  required Color color,
  required VoidCallback? onPressed,
}) {
  return Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      onPressed: onPressed,
      icon: Icon(
        icon,
        color: onPressed == null ? color.withValues(alpha: 0.35) : color,
        size: 22,
      ),
    ),
  );
}

Color _outcomeColor(BuildContext context, RfiValidationOutcome outcome) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  final AppPalette palette = AppPalette.of(context);
  return switch (outcome) {
    RfiValidationOutcome.approved => palette.success,
    RfiValidationOutcome.rejected =>
      dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed,
    RfiValidationOutcome.returned =>
      dark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
    RfiValidationOutcome.open => palette.mutedText,
  };
}

Color _decisionColor(BuildContext context, RfiValidationDecision decision) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  return switch (decision) {
    RfiValidationDecision.approve => AppPalette.of(context).success,
    RfiValidationDecision.reject =>
      dark ? const Color(0xFFFF8A93) : AppTheme.railwayRed,
    RfiValidationDecision.rectify =>
      dark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
  };
}

String _countLabel(int count) {
  if (count == 1) {
    return '1 record total';
  }
  return '$count records total';
}

String validationFailureMessage(Object error) {
  if (error is DioException) {
    final String? server = _serverText(error.response?.data);
    if (server != null) {
      return server;
    }
    return userFriendlyErrorMessage(error);
  }
  return error.toString();
}

String? _serverText(dynamic data) {
  if (data is String) {
    final String text = data.trim();
    if (text.isEmpty || text.startsWith('<')) {
      return null;
    }
    return text;
  }
  if (data is Map) {
    for (final String key in const <String>[
      'message',
      'error',
      'msg',
      'errorMessage',
      'detail',
    ]) {
      final Object? value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
  }
  return null;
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

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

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
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/codes_manuals_file_actions.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/datasources/codes_manuals_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/providers/codes_manuals_provider.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/widgets/codes_manuals_badges.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/widgets/codes_manuals_preview_dialog.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/widgets/codes_manuals_upload_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_clear_button.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_field.dart';

class CodesManualsListView extends ConsumerStatefulWidget {
  const CodesManualsListView({super.key});

  @override
  ConsumerState<CodesManualsListView> createState() =>
      _CodesManualsListViewState();
}

class _CodesManualsListViewState extends ConsumerState<CodesManualsListView> {
  final TextEditingController _search = TextEditingController();
  final GlobalKey<AppFilterSectionState> _filtersKey =
      GlobalKey<AppFilterSectionState>();
  Timer? _searchDebounce;
  String? _busyId;
  bool _uploading = false;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(codesManualsControllerProvider.notifier).setSearch(value);
    });
    setState(() {});
  }

  Future<void> _retry() {
    return ref.read(codesManualsControllerProvider.notifier).load();
  }

  Future<void> _onUpload() async {
    if (_uploading) {
      return;
    }
    setState(() => _uploading = true);
    try {
      final bool uploaded = await showCodesManualsUploadDialog(
        context: context,
        ref: ref,
      );
      if (!uploaded || !mounted) {
        return;
      }
      await ref.read(codesManualsControllerProvider.notifier).load();
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Upload',
        message: 'Reference uploaded successfully.',
      );
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<void> _onView(CodesManualsItem item) async {
    if (_busyId != null) {
      return;
    }
    setState(() => _busyId = 'view-${item.id}');
    try {
      await showCodesManualsPreviewDialog(
        context: context,
        ref: ref,
        id: item.id,
        title: item.title,
        fallbackName: item.fileName.isEmpty
            ? '${item.referenceNumber}.pdf'
            : item.fileName,
      );
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _onDownload(CodesManualsItem item, BuildContext origin) async {
    if (_busyId != null) {
      return;
    }
    setState(() => _busyId = 'download-${item.id}');
    try {
      final ({Uint8List bytes, String fileName}) file = await ref
          .read(codesManualsRemoteDataSourceProvider)
          .fetchFile(
            id: item.id,
            preview: false,
            fallbackName: item.fileName.isEmpty
                ? '${item.referenceNumber}.pdf'
                : item.fileName,
          );
      if (!mounted || !origin.mounted) {
        return;
      }
      await shareCodesManualsFile(
        bytes: file.bytes,
        fileName: file.fileName,
        sharePositionOrigin: _shareOrigin(origin),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Download',
        message: error is DioException
            ? userFriendlyErrorMessage(error)
            : error is StateError
            ? error.message
            : 'Unable to download this file.',
      );
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final CodesManualsState state = ref.watch(codesManualsControllerProvider);
    final bool failed = state.error != null;
    final List<CodesManualsItem> items = failed
        ? const <CodesManualsItem>[]
        : state.snapshot.items;
    final int total = failed ? 0 : state.snapshot.total;
    final int pageSize = state.query.pageSize < 1
        ? TablePage.defaultPageSize
        : state.query.pageSize;
    final int pageCount = total == 0
        ? 1
        : (state.snapshot.totalPages > 0
              ? state.snapshot.totalPages
              : (total / pageSize).ceil());
    int page = state.query.page < 1 ? 1 : state.query.page;
    if (page > pageCount) {
      page = pageCount;
    }
    final int start = total == 0 ? 0 : (page - 1) * pageSize;
    final int end = total == 0 ? 0 : math.min(start + items.length, total);
    final String label = total == 0
        ? 'Showing 0 to 0 of 0 records'
        : 'Showing ${start + 1} to $end of $total records';
    final bool showFooter = !failed && !state.loading;
    final bool toolbarBusy = _uploading || _busyId != null;

    return PagedTableColumn(
      header: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: state.loading || toolbarBusy),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: toolbarBusy ? null : _onUpload,
                    icon: const Icon(Icons.upload_rounded, size: 18),
                    label: const Text('Upload Reference'),
                  ),
                ),
                const SizedBox(height: 8),
                AppFilterSection(
                  key: _filtersKey,
                  initiallyExpanded: true,
                  activeCount: AppFilterSection.countActive(<String?>[
                    state.query.type,
                    state.query.discipline,
                    state.query.search,
                    state.query.sort == CodesManualsQuery.titleAsc
                        ? null
                        : state.query.sort,
                  ]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _FilterRows(
                        query: state.query,
                        enabled: !state.loading && !toolbarBusy,
                        onType: (String value) {
                          ref
                              .read(codesManualsControllerProvider.notifier)
                              .setType(value);
                        },
                        onDiscipline: (String value) {
                          ref
                              .read(codesManualsControllerProvider.notifier)
                              .setDiscipline(value);
                        },
                        onSort: (String value) {
                          ref
                              .read(codesManualsControllerProvider.notifier)
                              .setSort(value);
                        },
                        onClear: () {
                          _search.clear();
                          ref
                              .read(codesManualsControllerProvider.notifier)
                              .clearFilters();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _search,
                        enabled: !failed,
                        textInputAction: TextInputAction.search,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Search by title, number or key',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear',
                                  onPressed: () {
                                    _search.clear();
                                    _onSearchChanged('');
                                    setState(() {});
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
          ),
        ],
      ),
      body: failed
          ? _message(
              message: state.error is DioException
                  ? userFriendlyErrorMessage(state.error! as DioException)
                  : state.error.toString(),
              onRetry: _retry,
            )
          : state.loading && items.isEmpty
          ? const SizedBox.shrink()
          : items.isEmpty
          ? _message(
              message: 'No codes or manuals found.',
              onRetry: _retry,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              itemCount: items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: 8),
              itemBuilder: (BuildContext context, int index) {
                final CodesManualsItem item = items[index];
                final int serial = start + index + 1;
                final bool rowBusy = _busyId?.endsWith('-${item.id}') == true;
                return _CodesManualsCard(
                  serial: serial,
                  item: item,
                  busy: rowBusy,
                  onView: () => _onView(item),
                  onDownload: (BuildContext origin) =>
                      _onDownload(item, origin),
                );
              },
            ),
      footer: showFooter
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TablePaginationFooter(
                  label: label,
                  total: total,
                  page: page,
                  pageCount: pageCount,
                  pageSize: pageSize,
                  onPageChanged: (int next) {
                    ref
                        .read(codesManualsControllerProvider.notifier)
                        .setPage(next);
                  },
                  onPageSizeChanged: (int size) {
                    ref
                        .read(codesManualsControllerProvider.notifier)
                        .setPageSize(size);
                  },
                ),
                const _FooterNote(),
              ],
            )
          : const _FooterNote(),
    );
  }

  Widget _message({required String message, required VoidCallback? onRetry}) {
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

class _FilterRows extends StatelessWidget {
  const _FilterRows({
    required this.query,
    required this.enabled,
    required this.onType,
    required this.onDiscipline,
    required this.onSort,
    required this.onClear,
  });

  final CodesManualsQuery query;
  final bool enabled;
  final ValueChanged<String> onType;
  final ValueChanged<String> onDiscipline;
  final ValueChanged<String> onSort;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: AppTheme.fieldHeight,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: RfiFilterField(
                      label: 'Type',
                      value: query.type.isEmpty ? 'All' : query.type,
                      emptyLabel: 'All',
                      options: <RfiFilterOption>[
                        const RfiFilterOption(id: '', label: 'All'),
                        for (final String type
                            in CodesManualsQuery.documentTypes)
                          RfiFilterOption(id: type, label: type),
                      ],
                      selectedId: query.type,
                      onClear: query.type.isEmpty ? null : () => onType(''),
                      onPick: (RfiFilterOption option) => onType(option.id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RfiFilterField(
                      label: 'Discipline',
                      value:
                          query.discipline.isEmpty ? 'All' : query.discipline,
                      emptyLabel: 'All',
                      options: <RfiFilterOption>[
                        const RfiFilterOption(id: '', label: 'All'),
                        for (final String value
                            in CodesManualsQuery.disciplines)
                          RfiFilterOption(id: value, label: value),
                      ],
                      selectedId: query.discipline,
                      onClear: query.discipline.isEmpty
                          ? null
                          : () => onDiscipline(''),
                      onPick: (RfiFilterOption option) =>
                          onDiscipline(option.id),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: AppTheme.fieldHeight,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: RfiFilterField(
                      label: 'Sort',
                      value: query.sort == CodesManualsQuery.titleDesc
                          ? 'Title (Z-A)'
                          : 'Title (A-Z)',
                      options: const <RfiFilterOption>[
                        RfiFilterOption(
                          id: CodesManualsQuery.titleAsc,
                          label: 'Title (A-Z)',
                        ),
                        RfiFilterOption(
                          id: CodesManualsQuery.titleDesc,
                          label: 'Title (Z-A)',
                        ),
                      ],
                      selectedId: query.sort,
                      onClear: null,
                      onPick: (RfiFilterOption option) => onSort(option.id),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    child: RfiFilterClearButton(
                      label: 'Clear',
                      onPressed: enabled ? onClear : null,
                    ),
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

class _CodesManualsCard extends StatelessWidget {
  const _CodesManualsCard({
    required this.serial,
    required this.item,
    required this.busy,
    required this.onView,
    required this.onDownload,
  });

  final int serial;
  final CodesManualsItem item;
  final bool busy;
  final VoidCallback onView;
  final ValueChanged<BuildContext> onDownload;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AppPalette palette = AppPalette.of(context);

    return Material(
      color: palette.cardSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$serial.',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: palette.mutedText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.referenceNumber.isEmpty ? '—' : item.referenceNumber,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: palette.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                CodesManualsDisciplineBadge(discipline: item.discipline),
                CodesManualsDocumentTypeBadge(documentType: item.documentType),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : onView,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View'),
                  ),
                ),
                const SizedBox(width: 8),
                Builder(
                  builder: (BuildContext buttonContext) {
                    return Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => onDownload(buttonContext),
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = colors.brightness == Brightness.dark;
    final Color fill = dark
        ? colors.primary.withValues(alpha: 0.16)
        : const Color(0xFFD6E8FB);
    final Color textColor = dark
        ? colors.onSurface
        : const Color(0xFF0B2F63);

    return DecoratedBox(
      decoration: BoxDecoration(color: fill),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.info_outline_rounded, size: 18, color: textColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Reference details and amendments are as listed in the source document. Verify applicability before use.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textColor,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Rect _shareOrigin(BuildContext origin) {
  final RenderObject? box = origin.findRenderObject();
  if (box is RenderBox && box.hasSize) {
    final Offset topLeft = box.localToGlobal(Offset.zero);
    return topLeft & box.size;
  }
  final Size size = MediaQuery.sizeOf(origin);
  return Rect.fromLTWH(0, 0, size.width, size.height / 2);
}

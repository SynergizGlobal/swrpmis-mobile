import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_item.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_row.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/utils/site_photos_gallery.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/pages/project_overview_page.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/providers/works_providers.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photo_thumb.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photos_download.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photos_preview_dialog.dart';

enum _SitePhotosTab { gallery, compare, timeline }

class SiteImagesPage extends ConsumerStatefulWidget {
  const SiteImagesPage({
    super.key,
    required this.projectId,
    required this.fallbackName,
    this.embedded = false,
  });

  static const String routeName = 'works-site-images';
  static const String routePath = '/works/site-images/:projectId';

  final String projectId;
  final String fallbackName;

  /// When true, renders gallery content only (no Scaffold/AppBar) for hub embedding.
  final bool embedded;

  @override
  ConsumerState<SiteImagesPage> createState() => _SiteImagesPageState();
}

class _SiteImagesPageState extends ConsumerState<SiteImagesPage> {
  _SitePhotosTab _tab = _SitePhotosTab.gallery;
  SitePhotoSelection? _selection;
  String _search = '';
  final Map<String, bool> _expandedTypes = <String, bool>{};
  String _chip = SitePhotosGallery.allChip;
  DateTime? _fromDate;
  DateTime? _toDate;
  final Map<String, bool> _collapsedGroups = <String, bool>{};
  String _componentKey = '';
  String _leftPeriod = '';
  String _rightPeriod = '';
  int _leftPager = 0;
  int _rightPager = 0;
  bool _downloadingBoth = false;

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.goNamed(
      ProjectOverviewPage.routeName,
      pathParameters: <String, String>{'projectId': widget.projectId},
      queryParameters: <String, String>{
        if (widget.fallbackName.trim().isNotEmpty) 'name': widget.fallbackName,
      },
    );
  }

  void _selectStructure(SitePhotoSelection selection) {
    setState(() {
      _selection = selection;
      _chip = SitePhotosGallery.allChip;
      _fromDate = null;
      _toDate = null;
      _collapsedGroups.clear();
      _componentKey = '';
      _leftPeriod = '';
      _rightPeriod = '';
      _leftPager = 0;
      _rightPager = 0;
      _expandedTypes[selection.type] = true;
    });
  }

  void _openCompareOrTimeline(
    List<SitePhotoItem> structureItems,
    String component,
    _SitePhotosTab tab,
  ) {
    final List<SitePhotoComponentOption> options =
        SitePhotosGallery.componentOptions(structureItems);
    setState(() {
      _tab = tab;
      _componentKey = SitePhotosGallery.componentKeyForChip(options, component);
      _leftPeriod = '';
      _rightPeriod = '';
      _leftPager = 0;
      _rightPager = 0;
    });
  }

  Future<void> _pickDate({
    required bool from,
    required List<SitePhotoItem> structureItems,
  }) async {
    final ({String min, String max}) bounds = SitePhotosGallery.dateBounds(
      structureItems,
    );
    if (bounds.min.isEmpty || bounds.max.isEmpty) {
      return;
    }
    final DateTime first = DateTime.parse(bounds.min);
    final DateTime last = DateTime.parse(bounds.max);
    DateTime initial = from
        ? (_fromDate ?? first)
        : (_toDate ?? _fromDate ?? last);
    if (initial.isBefore(first)) {
      initial = first;
    }
    if (initial.isAfter(last)) {
      initial = last;
    }
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (from) {
        _fromDate = DateUtils.dateOnly(picked);
      } else {
        _toDate = DateUtils.dateOnly(picked);
      }
    });
  }

  Future<void> _openStructurePicker(List<SitePhotoItem> items) async {
    final SitePhotoSelection? picked =
        await showModalBottomSheet<SitePhotoSelection>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (BuildContext sheetContext) {
            return _StructurePickerSheet(
              items: items,
              search: _search,
              expandedTypes: Map<String, bool>.from(_expandedTypes),
              selected: _selection,
              onSearchChanged: (String value) =>
                  setState(() => _search = value),
              onToggleType: (String type) {
                setState(() {
                  _expandedTypes[type] = !(_expandedTypes[type] ?? false);
                });
              },
            );
          },
        );
    if (picked != null) {
      _selectStructure(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<SitePhotoRow>> photosAsync = ref.watch(
      sitePhotosProvider(widget.projectId),
    );

    final Widget body = photosAsync.when(
      loading: () => const AppFullscreenLoader(),
      error: (Object error, StackTrace _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                error is DioException
                    ? userFriendlyErrorMessage(error)
                    : error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    ref.invalidate(sitePhotosProvider(widget.projectId)),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (List<SitePhotoRow> rows) => _content(context, rows),
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => _goBack(context)),
        title: const Text('Site Photos'),
      ),
      body: body,
    );
  }

  Widget _content(BuildContext context, List<SitePhotoRow> rows) {
    final List<SitePhotoItem> items = SitePhotoItem.flatten(rows);
    if (items.isEmpty) {
      return const Center(child: Text('No Site Photos Available'));
    }

    final List<SitePhotoTypeNode> fullTree = SitePhotosGallery.tree(items);
    SitePhotoSelection? selection = _selection;
    if (selection == null ||
        SitePhotosGallery.forStructure(items, selection).isEmpty) {
      selection = SitePhotosGallery.defaultSelection(fullTree);
      if (selection != null && _selection != selection) {
        final SitePhotoSelection next = selection;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          setState(() {
            _selection = next;
            _expandedTypes[next.type] = true;
          });
        });
      }
    }

    final List<SitePhotoItem> structureItems = SitePhotosGallery.forStructure(
      items,
      selection,
    );
    final List<SitePhotoComponentOption> options =
        SitePhotosGallery.componentOptions(structureItems);
    final String componentKey = SitePhotosGallery.defaultComponentKey(
      options,
      current: _componentKey,
    );
    if (componentKey != _componentKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        setState(() => _componentKey = componentKey);
      });
    }

    final List<SitePhotoDateGroup> dates = SitePhotosGallery.dateGroups(
      structureItems,
      componentKey,
    );
    final ({String left, String right}) defaultPeriod =
        SitePhotosGallery.defaultComparePeriod(dates);
    final String leftPeriod =
        dates.any((SitePhotoDateGroup g) => g.dayKey == _leftPeriod)
        ? _leftPeriod
        : defaultPeriod.left;
    final String rightPeriod =
        dates.any((SitePhotoDateGroup g) => g.dayKey == _rightPeriod)
        ? _rightPeriod
        : defaultPeriod.right;
    if ((leftPeriod != _leftPeriod || rightPeriod != _rightPeriod) &&
        dates.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        setState(() {
          _leftPeriod = leftPeriod;
          _rightPeriod = rightPeriod;
          _leftPager = 0;
          _rightPager = 0;
        });
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: _pageHead(context),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: _structureBar(context, items, selection),
        ),
        if (selection != null) ...<Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: _structureHead(context, selection, structureItems),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: _tabs(context),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: switch (_tab) {
                _SitePhotosTab.gallery => _galleryTab(context, structureItems),
                _SitePhotosTab.compare => _compareTab(
                  context,
                  options: options,
                  componentKey: componentKey,
                  dates: dates,
                  leftPeriod: leftPeriod,
                  rightPeriod: rightPeriod,
                ),
                _SitePhotosTab.timeline => _timelineTab(
                  context,
                  options: options,
                  componentKey: componentKey,
                  dates: dates,
                ),
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _pageHead(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Site Photos – Structure Gallery',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
            children: <TextSpan>[
              const TextSpan(
                text:
                    'View site photos by structure, component and element · Project ID ',
              ),
              TextSpan(
                text: widget.projectId,
                style: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _structureBar(
    BuildContext context,
    List<SitePhotoItem> items,
    SitePhotoSelection? selection,
  ) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final String label = selection == null
        ? 'Select structure'
        : '${selection.structure} · ${selection.type}';
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        onTap: () => _openStructurePicker(items),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              Icon(Icons.account_tree_outlined, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Widget _structureHead(
    BuildContext context,
    SitePhotoSelection selection,
    List<SitePhotoItem> structureItems,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final String sections = SitePhotosGallery.sectionsLabel(structureItems);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                selection.structure,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (sections.isNotEmpty) 'Section : $sections',
                  'Structure Type : ${selection.type}',
                ].join('  |  '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Total Photos ${structureItems.length}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: cs.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _tabs(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _TabChip(
            label: 'Structure Photos',
            icon: Icons.photo_outlined,
            selected: _tab == _SitePhotosTab.gallery,
            onTap: () => setState(() => _tab = _SitePhotosTab.gallery),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _TabChip(
            label: 'Compare Photos',
            icon: Icons.compare_arrows_rounded,
            selected: _tab == _SitePhotosTab.compare,
            onTap: () => setState(() => _tab = _SitePhotosTab.compare),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _TabChip(
            label: 'Photo Timeline',
            icon: Icons.timeline_rounded,
            selected: _tab == _SitePhotosTab.timeline,
            onTap: () => setState(() => _tab = _SitePhotosTab.timeline),
          ),
        ),
      ],
    );
  }

  Widget _galleryTab(BuildContext context, List<SitePhotoItem> structureItems) {
    final List<SitePhotoItem> dated = SitePhotosGallery.inDateRange(
      structureItems,
      fromDate: _fromDate,
      toDate: _toDate,
    );
    final List<({String component, int count})> chips =
        SitePhotosGallery.componentChips(dated);
    final String chip =
        _chip == SitePhotosGallery.allChip ||
            chips.any((c) => c.component == _chip)
        ? _chip
        : SitePhotosGallery.allChip;
    final List<({String component, List<SitePhotoItem> photos})> groups =
        SitePhotosGallery.galleryGroups(dated, chip: chip);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: <Widget>[
              _FilterChip(
                label: 'All (${dated.length})',
                selected: chip == SitePhotosGallery.allChip,
                onTap: () => setState(() => _chip = SitePhotosGallery.allChip),
              ),
              for (final ({String component, int count}) item
                  in chips) ...<Widget>[
                const SizedBox(width: 6),
                _FilterChip(
                  label: '${item.component} (${item.count})',
                  selected: chip == item.component,
                  onTap: () => setState(() => _chip = item.component),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _DateChip(
                label: _fromDate == null
                    ? 'dd/mm/yyyy'
                    : DateFormat('dd/MM/yyyy').format(_fromDate!),
                onTap: () =>
                    _pickDate(from: true, structureItems: structureItems),
                onClear: _fromDate == null
                    ? null
                    : () => setState(() => _fromDate = null),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text('–'),
            ),
            Expanded(
              child: _DateChip(
                label: _toDate == null
                    ? 'dd/mm/yyyy'
                    : DateFormat('dd/MM/yyyy').format(_toDate!),
                onTap: () =>
                    _pickDate(from: false, structureItems: structureItems),
                onClear: _toDate == null
                    ? null
                    : () => setState(() => _toDate = null),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: groups.isEmpty
              ? const Center(child: Text('No photos for the selected filters'))
              : ListView.separated(
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final ({String component, List<SitePhotoItem> photos})
                    group = groups[index];
                    final bool collapsed =
                        _collapsedGroups[group.component] ?? false;
                    return _GalleryGroup(
                      component: group.component,
                      photos: group.photos,
                      collapsed: collapsed,
                      onToggle: () => setState(() {
                        _collapsedGroups[group.component] = !collapsed;
                      }),
                      onCompare: () => _openCompareOrTimeline(
                        structureItems,
                        group.component,
                        _SitePhotosTab.compare,
                      ),
                      onTimeline: () => _openCompareOrTimeline(
                        structureItems,
                        group.component,
                        _SitePhotosTab.timeline,
                      ),
                      onOpen: (int photoIndex) => showSitePhotosLightbox(
                        context: context,
                        items: group.photos,
                        index: photoIndex,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _componentDropdown({
    required List<SitePhotoComponentOption> options,
    required String componentKey,
  }) {
    final String? selected = options.any((o) => o.key == componentKey)
        ? componentKey
        : (options.isEmpty ? null : options.first.key);
    return DropdownButtonFormField<String>(
      key: ValueKey<String>('component-$selected-${options.length}'),
      isExpanded: true,
      isDense: true,
      initialValue: selected,
      decoration: const InputDecoration(
        labelText: 'Component / Element',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(),
      ),
      items: options
          .map(
            (SitePhotoComponentOption option) => DropdownMenuItem<String>(
              value: option.key,
              child: Text(
                '${option.label} (${option.count})',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          )
          .toList(),
      onChanged: (String? value) {
        if (value == null) {
          return;
        }
        setState(() {
          _componentKey = value;
          _leftPeriod = '';
          _rightPeriod = '';
          _leftPager = 0;
          _rightPager = 0;
        });
      },
    );
  }

  Widget _compareTab(
    BuildContext context, {
    required List<SitePhotoComponentOption> options,
    required String componentKey,
    required List<SitePhotoDateGroup> dates,
    required String leftPeriod,
    required String rightPeriod,
  }) {
    if (options.isEmpty) {
      return const Center(child: Text('No photos for this structure'));
    }
    SitePhotoDateGroup? left;
    SitePhotoDateGroup? right;
    for (final SitePhotoDateGroup group in dates) {
      if (group.dayKey == leftPeriod) {
        left = group;
      }
      if (group.dayKey == rightPeriod) {
        right = group;
      }
    }
    String label = '—';
    for (final SitePhotoComponentOption option in options) {
      if (option.key == componentKey) {
        label = option.label;
        break;
      }
    }
    final int? gap = SitePhotosGallery.gapDays(left, right);
    final SitePhotoItem? summaryPhoto = () {
      final SitePhotoDateGroup? source = dates.length > 1 ? right : left;
      if (source == null || source.photos.isEmpty) {
        return null;
      }
      return source.photos.first;
    }();
    final bool canPrev = SitePhotosGallery.canShiftCompare(
      dates: dates,
      leftKey: leftPeriod,
      rightKey: rightPeriod,
      delta: -1,
    );
    final bool canNext = SitePhotosGallery.canShiftCompare(
      dates: dates,
      leftKey: leftPeriod,
      rightKey: rightPeriod,
      delta: 1,
    );

    return ListView(
      children: <Widget>[
        _componentDropdown(options: options, componentKey: componentKey),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _periodDropdown(
                dates: dates,
                value: leftPeriod,
                onChanged: (String value) => setState(() {
                  _leftPeriod = value;
                  _leftPager = 0;
                }),
              ),
            ),
            IconButton(
              tooltip: 'Swap',
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() {
                final String tmp = _leftPeriod.isEmpty
                    ? leftPeriod
                    : _leftPeriod;
                _leftPeriod = _rightPeriod.isEmpty ? rightPeriod : _rightPeriod;
                _rightPeriod = tmp;
                final int pager = _leftPager;
                _leftPager = _rightPager;
                _rightPager = pager;
              }),
              icon: const Icon(Icons.swap_horiz_rounded, size: 20),
            ),
            Expanded(
              child: _periodDropdown(
                dates: dates,
                value: rightPeriod,
                onChanged: (String value) => setState(() {
                  _rightPeriod = value;
                  _rightPager = 0;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: canPrev
                    ? () => _shiftCompare(dates, leftPeriod, rightPeriod, -1)
                    : null,
                child: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: canNext
                    ? () => _shiftCompare(dates, leftPeriod, rightPeriod, 1)
                    : null,
                child: const Text('Next'),
              ),
            ),
          ],
        ),
        if (dates.length < 2) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            'Only one photo date is available for $label. Photos from at least two dates are needed for a side-by-side comparison.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool stacked = constraints.maxWidth < 640 || dates.length < 2;
            final Widget leftPane = _CompareSide(
              group: left,
              pager: _leftPager,
              onPager: (int value) => setState(() => _leftPager = value),
              onOpen: (List<SitePhotoItem> photos, int index) =>
                  showSitePhotosLightbox(
                    context: context,
                    items: photos,
                    index: index,
                  ),
            );
            final Widget rightPane = _CompareSide(
              group: right,
              pager: _rightPager,
              onPager: (int value) => setState(() => _rightPager = value),
              onOpen: (List<SitePhotoItem> photos, int index) =>
                  showSitePhotosLightbox(
                    context: context,
                    items: photos,
                    index: index,
                  ),
            );
            if (stacked) {
              return Column(
                children: <Widget>[
                  leftPane,
                  if (dates.length > 1) ...<Widget>[
                    const SizedBox(height: 8),
                    rightPane,
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(child: leftPane),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 48),
                  child: Icon(Icons.swap_horiz_rounded),
                ),
                Expanded(child: rightPane),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        _ProgressSummary(
          component: label,
          from: left?.photos.isNotEmpty == true
              ? left!.photos.first.dateWeekLabel
              : '—',
          to: right == null ? '—' : right.photos.first.dateWeekLabel,
          gap: gap == null ? '—' : '$gap day${gap == 1 ? '' : 's'}',
          photos: '${left?.photos.length ?? 0} → ${right?.photos.length ?? 0}',
          workStage: (summaryPhoto?.activity.isNotEmpty ?? false)
              ? summaryPhoto!.activity
              : '—',
          description: (summaryPhoto?.description.isNotEmpty ?? false)
              ? summaryPhoto!.description
              : '—',
          downloading: _downloadingBoth,
          onDownload: () => _downloadBoth(left, right),
        ),
      ],
    );
  }

  Widget _periodDropdown({
    required List<SitePhotoDateGroup> dates,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    final String? selected = dates.any((g) => g.dayKey == value)
        ? value
        : (dates.isEmpty ? null : dates.last.dayKey);
    return DropdownButtonFormField<String>(
      key: ValueKey<String>('period-$selected-${dates.length}-$value'),
      isExpanded: true,
      isDense: true,
      initialValue: selected,
      decoration: const InputDecoration(
        labelText: 'Compare Period',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(),
      ),
      items: dates
          .map(
            (SitePhotoDateGroup group) => DropdownMenuItem<String>(
              value: group.dayKey,
              child: Text(
                group.photos.first.dateWeekLabel,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          )
          .toList(),
      onChanged: (String? next) {
        if (next != null) {
          onChanged(next);
        }
      },
    );
  }

  void _shiftCompare(
    List<SitePhotoDateGroup> dates,
    String leftPeriod,
    String rightPeriod,
    int delta,
  ) {
    final int left = dates.indexWhere((g) => g.dayKey == leftPeriod);
    final int right = dates.indexWhere((g) => g.dayKey == rightPeriod);
    if (left < 0 || right < 0) {
      return;
    }
    setState(() {
      _leftPeriod = dates[left + delta].dayKey;
      _rightPeriod = dates[right + delta].dayKey;
      _leftPager = 0;
      _rightPager = 0;
    });
  }

  Future<void> _downloadBoth(
    SitePhotoDateGroup? left,
    SitePhotoDateGroup? right,
  ) async {
    if (_downloadingBoth) {
      return;
    }
    setState(() => _downloadingBoth = true);
    try {
      final List<String> files = <String>[];
      if (left != null && left.photos.isNotEmpty) {
        files.add(
          left.photos[_leftPager.clamp(0, left.photos.length - 1)].fileName,
        );
      }
      if (right != null && right.photos.isNotEmpty) {
        files.add(
          right.photos[_rightPager.clamp(0, right.photos.length - 1)].fileName,
        );
      }
      await downloadSitePhotos(
        context: context,
        ref: ref,
        fileNames: files,
        prefix: 'compare',
      );
    } finally {
      if (mounted) {
        setState(() => _downloadingBoth = false);
      }
    }
  }

  Widget _timelineTab(
    BuildContext context, {
    required List<SitePhotoComponentOption> options,
    required String componentKey,
    required List<SitePhotoDateGroup> dates,
  }) {
    if (options.isEmpty) {
      return const Center(child: Text('No photos for this structure'));
    }
    final int photoCount = dates.fold<int>(
      0,
      (int sum, SitePhotoDateGroup group) => sum + group.photos.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _componentDropdown(
                options: options,
                componentKey: componentKey,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${dates.length} date${dates.length == 1 ? '' : 's'} · $photoCount photos',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: dates.isEmpty
              ? const Center(child: Text('No dated photos for this component'))
              : LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: dates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final SitePhotoDateGroup group = dates[index];
                        final bool latest = index == dates.length - 1;
                        final SitePhotoItem photo = group.photos.first;
                        return SizedBox(
                          height: constraints.maxHeight,
                          child: _TimelineNode(
                            group: group,
                            photo: photo,
                            latest: latest,
                            onOpen: () => showSitePhotosLightbox(
                              context: context,
                              items: group.photos,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: selected ? cs.primary : cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 14, color: selected ? cs.onPrimary : cs.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? cs.onPrimary : cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primary : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: BorderSide(color: selected ? cs.primary : cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? cs.onPrimary : cs.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.onTap, this.onClear});

  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: <Widget>[
              const Icon(Icons.calendar_today_rounded, size: 13),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (onClear != null)
                InkWell(
                  onTap: onClear,
                  child: const Icon(Icons.close_rounded, size: 14),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryGroup extends StatelessWidget {
  const _GalleryGroup({
    required this.component,
    required this.photos,
    required this.collapsed,
    required this.onToggle,
    required this.onCompare,
    required this.onTimeline,
    required this.onOpen,
  });

  final String component;
  final List<SitePhotoItem> photos;
  final bool collapsed;
  final VoidCallback onToggle;
  final VoidCallback onCompare;
  final VoidCallback onTimeline;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    onTap: onToggle,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          collapsed
                              ? Icons.chevron_right_rounded
                              : Icons.expand_more_rounded,
                          size: 18,
                        ),
                        Flexible(
                          child: Text(
                            component,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${photos.length} Photos)',
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onCompare,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: const Text('Compare'),
                ),
                TextButton(
                  onPressed: onTimeline,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: const Text('Timeline'),
                ),
              ],
            ),
          ),
          if (!collapsed)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final SitePhotoItem photo = photos[index];
                  return _PhotoCard(photo: photo, onTap: () => onOpen(index));
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.photo, required this.onTap});

  final SitePhotoItem photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  SitePhotoThumb(fileName: photo.fileName),
                  const Positioned(right: 6, bottom: 6, child: _ZoomBadge()),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    photo.dateLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (photo.element.isNotEmpty)
                    Text(
                      photo.element,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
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

class _ZoomBadge extends StatelessWidget {
  const _ZoomBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xA60F172A),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(Icons.open_in_full_rounded, size: 12, color: Colors.white),
      ),
    );
  }
}

class _CompareSide extends StatelessWidget {
  const _CompareSide({
    required this.group,
    required this.pager,
    required this.onPager,
    required this.onOpen,
  });

  final SitePhotoDateGroup? group;
  final int pager;
  final ValueChanged<int> onPager;
  final void Function(List<SitePhotoItem> photos, int index) onOpen;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final List<SitePhotoItem> photos = group?.photos ?? const <SitePhotoItem>[];
    final int index = photos.isEmpty ? 0 : pager.clamp(0, photos.length - 1);
    final SitePhotoItem? photo = photos.isEmpty ? null : photos[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          photo?.dateWeekLabel ?? '—',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        const SizedBox(height: 6),
        AspectRatio(
          aspectRatio: 16 / 10,
          child: Material(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? const Center(child: Text('No photo for this date'))
                : InkWell(
                    onTap: () => onOpen(photos, index),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        SitePhotoThumb(fileName: photo.fileName),
                        const Positioned(
                          right: 6,
                          bottom: 6,
                          child: _ZoomBadge(),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        if (photos.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: index <= 0 ? null : () => onPager(index - 1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                '${index + 1} / ${photos.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: index >= photos.length - 1
                    ? null
                    : () => onPager(index + 1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        const SizedBox(height: 4),
        Text(
          photo?.caption ?? ' ',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({
    required this.component,
    required this.from,
    required this.to,
    required this.gap,
    required this.photos,
    required this.workStage,
    required this.description,
    required this.downloading,
    required this.onDownload,
  });

  final String component;
  final String from;
  final String to;
  final String gap;
  final String photos;
  final String workStage;
  final String description;
  final bool downloading;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    Widget line(String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: 88,
              child: Text(
                label,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Progress Summary',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            line('Component', component),
            line('From', from),
            line('To', to),
            line('Gap', gap),
            line('Photos', photos),
            line('Work Stage', workStage),
            line('Description', description),
            const SizedBox(height: 4),
            FilledButton.icon(
              onPressed: downloading ? null : onDownload,
              icon: downloading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded, size: 18),
              label: const Text('Download Both'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.group,
    required this.photo,
    required this.latest,
    required this.onOpen,
  });

  final SitePhotoDateGroup group;
  final SitePhotoItem photo;
  final bool latest;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 158,
      child: Column(
        children: <Widget>[
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: latest ? cs.primary : cs.surface,
              border: Border.all(color: cs.primary, width: 2.5),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            photo.dateLabel,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
          Text(
            '(Week ${sitePhotoIsoWeek(group.day)})',
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Material(
              color: cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: latest ? cs.primary : cs.outlineVariant,
                  width: latest ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onOpen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          SitePhotoThumb(fileName: photo.fileName),
                          if (group.photos.length > 1)
                            Positioned(
                              left: 6,
                              top: 6,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    '+${group.photos.length - 1}',
                                    style: TextStyle(
                                      color: cs.onPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const Positioned(
                            right: 6,
                            bottom: 6,
                            child: _ZoomBadge(),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                      child: Text(
                        photo.caption.isEmpty ? '—' : photo.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11),
                      ),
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

class _StructurePickerSheet extends StatefulWidget {
  const _StructurePickerSheet({
    required this.items,
    required this.search,
    required this.expandedTypes,
    required this.selected,
    required this.onSearchChanged,
    required this.onToggleType,
  });

  final List<SitePhotoItem> items;
  final String search;
  final Map<String, bool> expandedTypes;
  final SitePhotoSelection? selected;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onToggleType;

  @override
  State<_StructurePickerSheet> createState() => _StructurePickerSheetState();
}

class _StructurePickerSheetState extends State<_StructurePickerSheet> {
  late String _search;
  late Map<String, bool> _expanded;

  @override
  void initState() {
    super.initState();
    _search = widget.search;
    _expanded = Map<String, bool>.from(widget.expandedTypes);
    if (widget.selected != null) {
      _expanded[widget.selected!.type] = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<SitePhotoTypeNode> tree = SitePhotosGallery.tree(
      widget.items,
      search: _search,
    );
    final ColorScheme cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  hintText: 'Search structure (e.g., MNB 25)',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (String value) {
                  setState(() => _search = value);
                  widget.onSearchChanged(value);
                },
              ),
            ),
            Expanded(
              child: tree.isEmpty
                  ? const Center(child: Text('No match'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                      itemCount: tree.length,
                      itemBuilder: (BuildContext context, int index) {
                        final SitePhotoTypeNode node = tree[index];
                        final bool open =
                            _search.trim().isNotEmpty ||
                            (_expanded[node.type] ?? false);
                        return Column(
                          children: <Widget>[
                            ListTile(
                              dense: true,
                              leading: Icon(
                                open
                                    ? Icons.folder_open_rounded
                                    : Icons.folder_rounded,
                                color: cs.primary,
                              ),
                              title: Text(
                                '${node.type} (${node.total})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              trailing: Icon(
                                open
                                    ? Icons.expand_more_rounded
                                    : Icons.chevron_right_rounded,
                              ),
                              onTap: () {
                                setState(() {
                                  _expanded[node.type] =
                                      !(_expanded[node.type] ?? false);
                                });
                                widget.onToggleType(node.type);
                              },
                            ),
                            if (open)
                              for (final SitePhotoStructureNode structure
                                  in node.structures)
                                ListTile(
                                  dense: true,
                                  selected:
                                      widget.selected?.type == node.type &&
                                      widget.selected?.structure ==
                                          structure.name,
                                  leading: const Icon(
                                    Icons.foundation_outlined,
                                    size: 18,
                                  ),
                                  title: Text(
                                    '${structure.name} (${structure.count})',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () => Navigator.of(context).pop(
                                    SitePhotoSelection(
                                      type: node.type,
                                      structure: structure.name,
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_item.dart';
import 'package:swr_pmis_mobile/src/features/works/domain/entities/site_photo_row.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/providers/works_providers.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photo_broken_placeholder.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photos_download.dart';

/// Opens the web-style fullscreen lightbox for gallery / compare / timeline.
Future<void> showSitePhotosLightbox({
  required BuildContext context,
  required List<SitePhotoItem> items,
  int index = 0,
}) {
  if (items.isEmpty) {
    return Future<void>.value();
  }
  final int safeIndex = index.clamp(0, items.length - 1);
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xE6020617),
      pageBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) {
            return SitePhotosLightbox(items: items, initialIndex: safeIndex);
          },
    ),
  );
}

/// Legacy row preview used by older callers.
Future<void> showSitePhotosPreviewDialog({
  required BuildContext context,
  required SitePhotoRow row,
}) {
  return showSitePhotosLightbox(
    context: context,
    items: SitePhotoItem.flatten(<SitePhotoRow>[row]),
  );
}

class SitePhotosLightbox extends ConsumerStatefulWidget {
  const SitePhotosLightbox({
    super.key,
    required this.items,
    required this.initialIndex,
  });

  final List<SitePhotoItem> items;
  final int initialIndex;

  @override
  ConsumerState<SitePhotosLightbox> createState() => _SitePhotosLightboxState();
}

class _SitePhotosLightboxState extends ConsumerState<SitePhotosLightbox> {
  late int _index;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  SitePhotoItem get _item => widget.items[_index];

  void _close() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _step(int delta) {
    final int next = (_index + delta).clamp(0, widget.items.length - 1);
    if (next != _index) {
      setState(() => _index = next);
    }
  }

  Future<void> _download() async {
    if (_downloading) {
      return;
    }
    setState(() => _downloading = true);
    try {
      await downloadSitePhotos(
        context: context,
        ref: ref,
        fileNames: <String>[_item.fileName],
      );
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final SitePhotoItem item = _item;
    final bool canPrev = _index > 0;
    final bool canNext = _index < widget.items.length - 1;
    final String header = <String>[
      item.structure,
      item.componentLabel,
      item.dateWeekLabel,
    ].join(' · ');

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _close,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          header,
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Download',
                        onPressed: _downloading ? null : _download,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          foregroundColor: Colors.white,
                        ),
                        icon: _downloading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.download_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: _close,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Positioned.fill(
                          child: StructurePhotoViewer(
                            fileName: item.fileName,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _NavButton(
                            icon: Icons.chevron_left_rounded,
                            enabled: canPrev,
                            onPressed: () => _step(-1),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: _NavButton(
                            icon: Icons.chevron_right_rounded,
                            enabled: canNext,
                            onPressed: () => _step(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: <Widget>[
                            if (item.section.isNotEmpty && item.section != '—')
                              _FooterBit(label: 'Section', value: item.section),
                            if (item.activity.isNotEmpty)
                              _FooterBit(
                                label: 'Activity',
                                value: item.activity,
                              ),
                            if (item.description.isNotEmpty)
                              _FooterBit(
                                label: 'Description',
                                value: item.description,
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '${_index + 1} / ${widget.items.length}',
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: enabled ? onPressed : null,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: enabled ? 0.18 : 0.08),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white38,
      ),
      icon: Icon(icon, size: 28),
    );
  }
}

class _FooterBit extends StatelessWidget {
  const _FooterBit({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(
          color: Color(0xFFE2E8F0),
          fontSize: 12,
          height: 1.3,
        ),
        children: <TextSpan>[
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}

/// Loads `/Rfi-Storage/uploads/siteImages/{fileName}` with a UI watchdog so loading never
/// traps the user on a blank spinner.
class StructurePhotoViewer extends ConsumerStatefulWidget {
  const StructurePhotoViewer({
    super.key,
    required this.fileName,
    this.fit = BoxFit.contain,
  });

  final String fileName;
  final BoxFit fit;

  @override
  ConsumerState<StructurePhotoViewer> createState() =>
      _StructurePhotoViewerState();
}

class _StructurePhotoViewerState extends ConsumerState<StructurePhotoViewer> {
  static const Duration _watchdog = Duration(seconds: 22);

  Timer? _watchdogTimer;
  bool _timedOut = false;
  bool _settled = false;

  @override
  void initState() {
    super.initState();
    _armWatchdog();
  }

  @override
  void didUpdateWidget(covariant StructurePhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fileName != widget.fileName) {
      _timedOut = false;
      _settled = false;
      _armWatchdog();
    }
  }

  @override
  void dispose() {
    _watchdogTimer?.cancel();
    super.dispose();
  }

  void _armWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(_watchdog, () {
      if (!mounted || _settled) {
        return;
      }
      setState(() => _timedOut = true);
    });
  }

  void _markSettled() {
    if (_settled) {
      return;
    }
    _settled = true;
    _watchdogTimer?.cancel();
  }

  String _errorMessage(Object error) {
    final String text = error.toString();
    if (text.contains('404') || text.toLowerCase().contains('not found')) {
      return 'Photo file not found';
    }
    if (error is DioException) {
      return userFriendlyErrorMessage(error);
    }
    if (_timedOut) {
      return 'Timed out loading photo';
    }
    return 'Image unavailable';
  }

  @override
  Widget build(BuildContext context) {
    final String trimmed = widget.fileName.trim();
    if (trimmed.isEmpty) {
      return const SitePhotoBrokenPlaceholder(
        message: 'No photo file on this row',
      );
    }
    if (_timedOut) {
      return const SitePhotoBrokenPlaceholder(
        message: 'Timed out loading photo',
      );
    }

    final AsyncValue<Uint8List> photoAsync = ref.watch(
      structurePhotoBytesProvider(trimmed),
    );

    ref.listen<AsyncValue<Uint8List>>(structurePhotoBytesProvider(trimmed), (
      AsyncValue<Uint8List>? previous,
      AsyncValue<Uint8List> next,
    ) {
      if (!next.isLoading) {
        _markSettled();
      }
    });

    return photoAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace _) =>
          SitePhotoBrokenPlaceholder(message: _errorMessage(error)),
      data: (Uint8List bytes) {
        if (bytes.isEmpty) {
          return const SitePhotoBrokenPlaceholder(message: 'Image unavailable');
        }
        return InteractiveViewer(
          minScale: 0.8,
          maxScale: 4,
          child: Center(
            child: Image.memory(
              bytes,
              fit: widget.fit,
              gaplessPlayback: true,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? _) {
                    return const SitePhotoBrokenPlaceholder(
                      message: 'Image unavailable',
                    );
                  },
            ),
          ),
        );
      },
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/providers/works_providers.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/widgets/site_photo_broken_placeholder.dart';

/// Compact gallery thumbnail using the same byte fetch as the full viewer.
class SitePhotoThumb extends ConsumerWidget {
  const SitePhotoThumb({
    super.key,
    required this.fileName,
    this.fit = BoxFit.cover,
  });

  final String fileName;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String trimmed = fileName.trim();
    if (trimmed.isEmpty) {
      return const SitePhotoBrokenPlaceholder(message: 'No photo file');
    }
    final AsyncValue<Uint8List> photoAsync = ref.watch(
      structurePhotoBytesProvider(trimmed),
    );
    return photoAsync.when(
      loading: () => const ColoredBox(
        color: Color(0xFFEEF2F7),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (Object error, StackTrace _) =>
          const SitePhotoBrokenPlaceholder(message: 'Image unavailable'),
      data: (Uint8List bytes) {
        if (bytes.isEmpty) {
          return const SitePhotoBrokenPlaceholder(message: 'Image unavailable');
        }
        return Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (BuildContext context, Object error, StackTrace? _) {
            return const SitePhotoBrokenPlaceholder(
              message: 'Image unavailable',
            );
          },
        );
      },
    );
  }
}

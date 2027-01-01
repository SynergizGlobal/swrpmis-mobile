import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/works/presentation/providers/works_providers.dart';

Future<void> downloadSitePhotos({
  required BuildContext context,
  required WidgetRef ref,
  required List<String> fileNames,
  String prefix = 'site_photo',
}) async {
  final List<String> names = fileNames
      .map((String name) => name.trim())
      .where((String name) => name.isNotEmpty)
      .toList();
  if (names.isEmpty) {
    await AppDialog.show(
      context,
      title: 'Download unavailable',
      message: 'No photos are available to download.',
      variant: AppDialogVariant.warning,
    );
    return;
  }

  try {
    final Directory directory = await getTemporaryDirectory();
    final String stamp = DateTime.now().millisecondsSinceEpoch.toString();
    final List<XFile> files = <XFile>[];
    Object? lastError;

    for (int i = 0; i < names.length; i++) {
      final String fileName = names[i];
      try {
        final Uint8List bytes = await ref.read(
          structurePhotoBytesProvider(fileName).future,
        );
        final String safeName = _safeFileName(
          fileName,
          prefix: prefix,
          index: i,
          stamp: stamp,
        );
        final File file = File(p.join(directory.path, safeName));
        await file.writeAsBytes(bytes, flush: true);
        files.add(
          XFile(file.path, name: safeName, mimeType: _mimeForPhoto(safeName)),
        );
      } catch (error) {
        lastError = error;
      }
    }

    if (!context.mounted) {
      return;
    }
    if (files.isEmpty) {
      await AppDialog.show(
        context,
        title: 'Download unavailable',
        message: lastError == null
            ? 'No photos are available to download.'
            : (lastError is DioException
                  ? userFriendlyErrorMessage(lastError)
                  : lastError.toString()),
        variant: AppDialogVariant.warning,
      );
      return;
    }

    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final Rect origin = box == null
        ? const Rect.fromLTWH(0, 0, 1, 1)
        : box.localToGlobal(Offset.zero) & box.size;

    try {
      await SharePlus.instance.share(
        ShareParams(files: files, sharePositionOrigin: origin),
      );
    } catch (_) {
      for (final XFile file in files) {
        await SharePlus.instance.share(
          ShareParams(files: <XFile>[file], sharePositionOrigin: origin),
        );
      }
    }

    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          files.length == 1
              ? 'Downloaded 1 photo'
              : 'Downloaded ${files.length} photos',
        ),
      ),
    );
  } catch (error) {
    if (!context.mounted) {
      return;
    }
    await AppDialog.show(
      context,
      title: 'Download failed',
      message: error is DioException
          ? userFriendlyErrorMessage(error)
          : error.toString(),
      variant: AppDialogVariant.error,
    );
  }
}

String _safeFileName(
  String fileName, {
  required String prefix,
  required int index,
  required String stamp,
}) {
  final String base = p.basename(fileName.trim());
  final String sanitized = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final String name = sanitized.isEmpty ? 'photo.jpg' : sanitized;
  return '${prefix}_${index}_${stamp}_$name';
}

String _mimeForPhoto(String fileName) {
  final String lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) {
    return 'image/png';
  }
  if (lower.endsWith('.webp')) {
    return 'image/webp';
  }
  if (lower.endsWith('.gif')) {
    return 'image/gif';
  }
  return 'image/jpeg';
}

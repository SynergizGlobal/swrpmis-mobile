import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_validation_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

/// Wide validation history with per-row site images and files. Scrolls
/// horizontally so columns are not clipped on a phone.
class RfiValidationHistoryTable extends ConsumerWidget {
  const RfiValidationHistoryTable({
    super.key,
    required this.rows,
    required this.headers,
    this.format = rfiValidationBlank,
    this.headingColor,
    this.siteImagesViewOnly = false,
    this.showFileDescriptions = false,
  });

  final List<RfiValidationHistoryRow> rows;
  final List<String> headers;
  final String Function(String value) format;
  final Color? headingColor;

  /// Log preview matches web: Site Images shows **View** only.
  final bool siteImagesViewOnly;

  /// Log preview shows `Description: {description}` under each supporting file.
  final bool showFileDescriptions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Color header =
        headingColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF334155)
            : const Color(0xFF4B5563));
    final Color onSurface =
        Theme.of(context).textTheme.bodyMedium?.color ??
        Theme.of(context).colorScheme.onSurface;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        return SizedBox(
          width: width,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              dataRowMinHeight: 40,
              dataRowMaxHeight: double.infinity,
              headingRowColor: WidgetStatePropertyAll<Color>(header),
              headingTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              dataTextStyle: TextStyle(
                color: onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              columns: <DataColumn>[
                for (final String headerLabel in headers)
                  DataColumn(label: Text(headerLabel)),
              ],
              rows: <DataRow>[
                for (int i = 0; i < rows.length; i++)
                  DataRow(
                    cells: <DataCell>[
                      DataCell(Text('${i + 1}')),
                      DataCell(Text(format(rows[i].validationType))),
                      DataCell(Text(format(rows[i].senderName))),
                      DataCell(Text(format(rows[i].validatorName))),
                      DataCell(Text(format(rows[i].sentOn))),
                      DataCell(Text(format(rows[i].validatedOn))),
                      DataCell(Text(format(rows[i].remarks))),
                      DataCell(
                        SizedBox(
                          width: 160,
                          child: Text(format(rows[i].comment)),
                        ),
                      ),
                      DataCell(
                        _SiteImagesCell(
                          images: rows[i].siteImages,
                          empty: rfiValidationBlank(''),
                          viewOnly: siteImagesViewOnly,
                        ),
                      ),
                      DataCell(
                        _FilesCell(
                          files: rows[i].files,
                          empty: rfiValidationBlank(''),
                          showDescription: showFileDescriptions,
                        ),
                      ),
                      DataCell(
                        Text(format(rows[i].status).replaceAll('_', ' ')),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SiteImagesCell extends ConsumerWidget {
  const _SiteImagesCell({
    required this.images,
    required this.empty,
    required this.viewOnly,
  });

  final List<RfiValidationSiteImage> images;
  final String empty;
  final bool viewOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (images.isEmpty) {
      return Text(empty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final RfiValidationSiteImage image in images)
          _AttachmentLine(
            name: viewOnly
                ? ''
                : _shownName(image.originalFileName, image.fileName),
            showName: !viewOnly,
            onView: image.id.isEmpty
                ? null
                : () => _viewSiteImage(context, ref, image),
          ),
      ],
    );
  }
}

class _FilesCell extends ConsumerWidget {
  const _FilesCell({
    required this.files,
    required this.empty,
    required this.showDescription,
  });

  final List<RfiValidationSupportFile> files;
  final String empty;
  final bool showDescription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (files.isEmpty) {
      return Text(empty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final RfiValidationSupportFile file in files)
          _AttachmentLine(
            name: _shownName(file.originalFileName, file.fileName),
            description: showDescription
                ? 'Description: ${rfiValidationBlank(file.description)}'
                : '',
            onView: file.id.isEmpty
                ? null
                : () => _viewFile(context, ref, file),
          ),
      ],
    );
  }
}

class _AttachmentLine extends StatelessWidget {
  const _AttachmentLine({
    required this.name,
    required this.onView,
    this.showName = true,
    this.description = '',
  });

  final String name;
  final VoidCallback? onView;
  final bool showName;
  final String description;

  @override
  Widget build(BuildContext context) {
    final Color muted = AppPalette.of(context).mutedText;
    final Widget view = onView != null
        ? TextButton(
            onPressed: onView,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'View',
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF93C5FD)
                    : const Color(0xFF2563EB),
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text('—', style: TextStyle(color: muted, fontSize: 12)),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (showName)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    name.isEmpty ? '—' : name,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              view,
            ],
          ),
          if (description.trim().isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(
                description,
                style: TextStyle(
                  color: muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _shownName(String originalFileName, String fileName) {
  final String original = originalFileName.trim();
  if (original.isNotEmpty) {
    return original;
  }
  return fileName.trim();
}

Future<void> _viewSiteImage(
  BuildContext context,
  WidgetRef ref,
  RfiValidationSiteImage image,
) async {
  try {
    final Uint8List bytes = await ref
        .read(rfiValidationRemoteDataSourceProvider)
        .viewSiteImage(image.id);
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(child: Image.memory(bytes)),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: 'Close',
                    color: Colors.white,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  } on Object {
    if (!context.mounted) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: 'Could not open image',
      message: 'This site image is not available yet.',
    );
  }
}

Future<void> _viewFile(
  BuildContext context,
  WidgetRef ref,
  RfiValidationSupportFile file,
) async {
  try {
    final Uint8List bytes = await ref
        .read(rfiValidationRemoteDataSourceProvider)
        .viewFile(file.id);
    if (!context.mounted) {
      return;
    }
    if (RfiStoredFile.looksLikeImage(bytes)) {
      await showDialog<void>(
        context: context,
        useRootNavigator: true,
        builder: (BuildContext dialogContext) {
          return Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: InteractiveViewer(
                    child: Center(child: Image.memory(bytes)),
                  ),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      color: Colors.white,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
      return;
    }
    final Directory directory = await getTemporaryDirectory();
    final String name = _shownName(file.originalFileName, file.fileName);
    final String safe = (name.isEmpty ? 'validation-file.bin' : name)
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final File out = File('${directory.path}/$safe');
    await out.writeAsBytes(bytes, flush: true);
    if (!context.mounted) {
      return;
    }
    final Size size = MediaQuery.sizeOf(context);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(out.path, name: safe)],
        sharePositionOrigin: Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 2,
          height: 2,
        ),
      ),
    );
  } on Object {
    if (!context.mounted) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: 'Could not open file',
      message: 'This file is not available yet.',
    );
  }
}

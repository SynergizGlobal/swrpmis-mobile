import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/codes_manuals_file_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

Future<void> openIssueAttachmentBytes(
  BuildContext context, {
  required Uint8List bytes,
  required String fileName,
  Rect? sharePositionOrigin,
}) async {
  final bool isPdf =
      RfiStoredFile.looksLikePdf(bytes) ||
      fileName.toLowerCase().endsWith('.pdf');
  final bool isImage =
      RfiStoredFile.looksLikeImage(bytes) || _looksLikeImageName(fileName);
  if (!isPdf && !isImage) {
    await shareCodesManualsFile(
      bytes: bytes,
      fileName: fileName,
      sharePositionOrigin: sharePositionOrigin,
    );
    return;
  }
  await showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (BuildContext dialogContext) {
      return _IssueAttachmentPreviewDialog(
        bytes: bytes,
        fileName: fileName,
        isPdf: isPdf,
      );
    },
  );
}

bool _looksLikeImageName(String name) {
  final String lower = name.trim().toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.bmp');
}

class _IssueAttachmentPreviewDialog extends StatefulWidget {
  const _IssueAttachmentPreviewDialog({
    required this.bytes,
    required this.fileName,
    required this.isPdf,
  });

  final Uint8List bytes;
  final String fileName;
  final bool isPdf;

  @override
  State<_IssueAttachmentPreviewDialog> createState() =>
      _IssueAttachmentPreviewDialogState();
}

class _IssueAttachmentPreviewDialogState
    extends State<_IssueAttachmentPreviewDialog> {
  PdfControllerPinch? _pdfController;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.isPdf) {
      _pdfController = PdfControllerPinch(
        document: PdfDocument.openData(widget.bytes),
      );
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Dialog.fullscreen(
      backgroundColor: colors.surface,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(
          title: Text(
            widget.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Download / Share',
              icon: const Icon(Icons.download_rounded),
              onPressed: () => shareCodesManualsFile(
                bytes: widget.bytes,
                fileName: widget.fileName,
              ),
            ),
          ],
        ),
        body: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => shareCodesManualsFile(
                          bytes: widget.bytes,
                          fileName: widget.fileName,
                        ),
                        icon: const Icon(Icons.download_rounded),
                        label: const Text('Download / Share'),
                      ),
                    ],
                  ),
                ),
              )
            : widget.isPdf
            ? PdfViewPinch(
                controller: _pdfController!,
                onDocumentError: (Object err) {
                  if (!mounted) {
                    return;
                  }
                  setState(() {
                    _error = 'Could not preview ${widget.fileName}.';
                  });
                },
              )
            : InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: Center(
                  child: Image.memory(widget.bytes, fit: BoxFit.contain),
                ),
              ),
      ),
    );
  }
}

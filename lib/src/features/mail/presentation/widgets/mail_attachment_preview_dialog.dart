import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/document_repository_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/mail_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

Future<void> showMailAttachmentPreviewDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MailThreadAttachment attachment,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    builder: (BuildContext context) {
      return MailAttachmentPreviewDialog(attachment: attachment);
    },
  );
}

class MailAttachmentPreviewDialog extends ConsumerStatefulWidget {
  const MailAttachmentPreviewDialog({super.key, required this.attachment});

  final MailThreadAttachment attachment;

  @override
  ConsumerState<MailAttachmentPreviewDialog> createState() =>
      _MailAttachmentPreviewDialogState();
}

class _MailAttachmentPreviewDialogState
    extends ConsumerState<MailAttachmentPreviewDialog> {
  static const double _zoomStep = 1.25;

  PdfControllerPinch? _pdfController;
  Uint8List? _imageBytes;
  bool _loading = true;
  String? _error;
  String _fileName = '';

  @override
  void initState() {
    super.initState();
    _fileName = widget.attachment.name;
    Future<void>.microtask(_open);
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  Future<Uint8List> _loadBytes() async {
    final MailThreadAttachment file = widget.attachment;
    if (file.canOpenFromServer) {
      final ({Uint8List bytes, String fileName}) result = await ref
          .read(mailRemoteDataSourceProvider)
          .fetchAttachment(
            attachmentId: file.id!,
            preview: true,
            fallbackName: file.name,
          );
      _fileName = result.fileName;
      return result.bytes;
    }
    if (file.canOpenFromRepository) {
      return ref
          .read(documentRepositoryRemoteDataSourceProvider)
          .download(id: file.repositoryDocumentId!);
    }
    throw StateError(
      'Preview is available after the message is sent to the server.',
    );
  }

  Future<void> _open() async {
    setState(() {
      _loading = true;
      _error = null;
      _imageBytes = null;
    });
    _pdfController?.dispose();
    _pdfController = null;

    try {
      final Uint8List bytes = await _loadBytes();
      if (!mounted) {
        return;
      }
      if (RfiStoredFile.looksLikeImage(bytes) ||
          _looksLikeImageName(_fileName)) {
        setState(() {
          _imageBytes = bytes;
          _loading = false;
        });
        return;
      }
      if (!RfiStoredFile.looksLikePdf(bytes) && !_looksLikePdfName(_fileName)) {
        setState(() {
          _loading = false;
          _error =
              'Preview is available for PDF and image files. Use Download to open this file.';
        });
        return;
      }
      setState(() {
        _pdfController = PdfControllerPinch(
          document: PdfDocument.openData(bytes),
        );
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is DioException
            ? userFriendlyErrorMessage(error)
            : error is StateError
            ? error.message
            : 'Could not open this file. Check your connection and try again.';
      });
    }
  }

  void _zoomBy(double factor) {
    final PdfControllerPinch? controller = _pdfController;
    if (controller == null) {
      return;
    }
    try {
      final Rect view = controller.viewRect;
      final Offset center = Offset(view.width / 2, view.height / 2);
      final Matrix4 next = Matrix4.copy(controller.value)
        ..translateByDouble(center.dx, center.dy, 0, 1)
        ..scaleByDouble(factor, factor, 1, 1)
        ..translateByDouble(-center.dx, -center.dy, 0, 1);
      controller.goTo(destination: next);
    } on Object {
      // Controller not ready yet.
    }
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String heading =
        widget.attachment.name.trim().isEmpty
            ? 'Attachment'
            : widget.attachment.name.trim();
    final bool canZoom = _pdfController != null && _error == null;

    return Dialog.fullscreen(
      backgroundColor: colors.surface,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(
          title: Text(heading, maxLines: 1, overflow: TextOverflow.ellipsis),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: _close,
            icon: const Icon(Icons.close_rounded),
          ),
          actions: <Widget>[
            if (canZoom) ...<Widget>[
              IconButton(
                tooltip: 'Zoom out',
                onPressed: () => _zoomBy(1 / _zoomStep),
                icon: const Icon(Icons.zoom_out_rounded),
              ),
              IconButton(
                tooltip: 'Zoom in',
                onPressed: () => _zoomBy(_zoomStep),
                icon: const Icon(Icons.zoom_in_rounded),
              ),
            ],
          ],
        ),
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const AppFullscreenLoader();
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.description_outlined,
                size: 40,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _open,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_imageBytes != null) {
      return InteractiveViewer(
        minScale: 0.5,
        maxScale: 4,
        child: Center(child: Image.memory(_imageBytes!, fit: BoxFit.contain)),
      );
    }
    final PdfControllerPinch controller = _pdfController!;
    return PdfViewPinch(
      controller: controller,
      backgroundDecoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
      ),
      onDocumentError: (Object error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _error = 'Could not open ${_fileName.isEmpty ? 'this PDF' : _fileName}.';
          _pdfController?.dispose();
          _pdfController = null;
        });
      },
    );
  }
}

bool _looksLikePdfName(String name) => name.toLowerCase().endsWith('.pdf');

bool _looksLikeImageName(String name) {
  final String lower = name.toLowerCase();
  return lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp');
}
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/document_repository_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/mail_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/mail_attachment_file_actions.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/widgets/mail_attachment_preview_dialog.dart';
import 'package:swr_pmis_mobile/src/features/mail/presentation/widgets/mail_ui_helpers.dart';

class MailThreadAttachmentsSection extends ConsumerStatefulWidget {
  const MailThreadAttachmentsSection({
    super.key,
    required this.attachments,
  });

  final List<MailThreadAttachment> attachments;

  @override
  ConsumerState<MailThreadAttachmentsSection> createState() =>
      _MailThreadAttachmentsSectionState();
}

class _MailThreadAttachmentsSectionState
    extends ConsumerState<MailThreadAttachmentsSection> {
  String? _busyKey;

  bool _isBusy(MailThreadAttachment file, String action) {
    return _busyKey == '$action-${file.name}-${file.id ?? 0}';
  }

  Rect? _shareOrigin(BuildContext origin) {
    final RenderBox? box = origin.findRenderObject() as RenderBox?;
    if (box == null) {
      return null;
    }
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _preview(MailThreadAttachment file) async {
    if (_busyKey != null) {
      return;
    }
    if (!file.canPreviewOrDownload) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Preview',
        message:
            'Attachments can be previewed after the message is saved or sent.',
      );
      return;
    }
    setState(() => _busyKey = 'preview-${file.name}-${file.id ?? 0}');
    try {
      await showMailAttachmentPreviewDialog(
        context: context,
        ref: ref,
        attachment: file,
      );
    } finally {
      if (mounted) {
        setState(() => _busyKey = null);
      }
    }
  }

  Future<void> _download(
    MailThreadAttachment file,
    BuildContext origin,
  ) async {
    if (_busyKey != null) {
      return;
    }
    if (!file.canPreviewOrDownload) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Download',
        message:
            'Attachments can be downloaded after the message is saved or sent.',
      );
      return;
    }
    setState(() => _busyKey = 'download-${file.name}-${file.id ?? 0}');
    try {
      final ({Uint8List bytes, String fileName}) result;
      if (file.canOpenFromServer) {
        result = await ref.read(mailRemoteDataSourceProvider).fetchAttachment(
          attachmentId: file.id!,
          preview: false,
          fallbackName: file.name,
        );
      } else {
        final Uint8List bytes = await ref
            .read(documentRepositoryRemoteDataSourceProvider)
            .download(id: file.repositoryDocumentId!);
        result = (bytes: bytes, fileName: file.name);
      }
      if (!mounted || !origin.mounted) {
        return;
      }
      await shareMailAttachmentFile(
        bytes: result.bytes,
        fileName: result.fileName,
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
        setState(() => _busyKey = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Attachments',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: MailTheme.heading(context),
          ),
        ),
        const SizedBox(height: 6),
        for (final MailThreadAttachment file in widget.attachments)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: palette.borderSubtle),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _isBusy(file, 'preview') ? null : () => _preview(file),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.insert_drive_file_outlined,
                        size: 20,
                        color: MailTheme.pillForeground(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Builder(
                        builder: (BuildContext origin) {
                          final bool downloading = _isBusy(file, 'download');
                          final bool previewing = _isBusy(file, 'preview');
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Preview',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: previewing
                                    ? null
                                    : () => _preview(file),
                                icon: previewing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        Icons.visibility_outlined,
                                        size: 20,
                                        color: scheme.primary,
                                      ),
                              ),
                              IconButton(
                                tooltip: 'Download',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: downloading
                                    ? null
                                    : () => _download(file, origin),
                                icon: downloading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        Icons.download_rounded,
                                        size: 20,
                                        color: scheme.primary,
                                      ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
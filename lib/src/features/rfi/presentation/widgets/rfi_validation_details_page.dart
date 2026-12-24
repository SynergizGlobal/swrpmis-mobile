import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_validation_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_uploads.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_validation_provider.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

final rfiValidationSiteImageBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((Ref ref, String id) {
      return ref.read(rfiValidationRemoteDataSourceProvider).viewSiteImage(id);
    });

class RfiValidationDetailsPage extends ConsumerStatefulWidget {
  const RfiValidationDetailsPage({
    super.key,
    required this.row,
    required this.isValidator,
  });

  final RfiValidationRow row;
  final bool isValidator;

  /// Returns `true` when a validation decision was saved.
  static Future<bool> open(
    BuildContext context, {
    required RfiValidationRow row,
    required bool isValidator,
  }) async {
    final bool? saved = await Navigator.of(context, rootNavigator: true)
        .push<bool>(
          MaterialPageRoute<bool>(
            fullscreenDialog: true,
            builder: (_) =>
                RfiValidationDetailsPage(row: row, isValidator: isValidator),
          ),
        );
    return saved == true;
  }

  @override
  ConsumerState<RfiValidationDetailsPage> createState() =>
      _RfiValidationDetailsPageState();
}

class _RfiValidationDetailsPageState
    extends ConsumerState<RfiValidationDetailsPage> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _comment = TextEditingController();
  final TextEditingController _fileDescription = TextEditingController();

  RfiValidationDetails? _details;
  Object? _error;
  bool _loading = true;
  bool _busy = false;
  double? _uploadProgress;
  String _remarks = rfiValidationRemarkPlaceholder;
  final List<_PendingLocalFile> _pendingImages = <_PendingLocalFile>[];
  final List<_PendingLocalFile> _pendingFiles = <_PendingLocalFile>[];

  bool get _canDecide => rfiValidationCanDecide(
    isValidator: widget.isValidator,
    status: widget.row.status,
  );

  String? get _validationId =>
      rfiValidationUploadValidationId(widget.row, details: _details);

  String? get _rfiId => rfiValidationUploadRfiId(widget.row, details: _details);

  bool get _hasPendingUploads => rfiValidationHasPendingUploads(
    pendingImageCount: _pendingImages.length,
    pendingFileCount: _pendingFiles.length,
  );

  @override
  void initState() {
    super.initState();
    _remarks = rfiValidationSelectedRemark(widget.row.remarks);
    _comment.text = clampRfiValidationComment(widget.row.comment);
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _comment.dispose();
    _fileDescription.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (ref.read(offlineModeProvider)) {
      setState(() {
        _details = RfiValidationDetails(
          rfiNumber: widget.row.stringRfiId ?? '',
          rfiCategory: widget.row.rfiCategory ?? '',
          projectName: widget.row.projectName ?? '',
          contractName: widget.row.contractName ?? '',
          rfiReOpened: widget.row.isRfiReOpened,
          reopenReason: '',
          siteImages: const <RfiValidationSiteImage>[],
          files: const <RfiValidationSupportFile>[],
        );
        _loading = false;
        _error = null;
      });
      return;
    }
    final String? validationId = rfiValidationUploadValidationId(widget.row);
    if (validationId == null) {
      setState(() {
        _loading = false;
        _error = 'This RFI does not have a validation id yet.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final RfiValidationDetails details = await ref
          .read(rfiValidationRemoteDataSourceProvider)
          .fetchDetails(validationId);
      if (!mounted) {
        return;
      }
      ref.invalidate(rfiValidationSiteImageBytesProvider);
      setState(() {
        _details = details;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _pickGallery() async {
    try {
      final List<XFile> files = await _picker.pickMultiImage();
      if (files.isEmpty) {
        return;
      }
      await _addPickedImages(files);
    } on Object catch (error) {
      await _showError('Could not pick images', error);
    }
  }

  Future<void> _pickCamera() async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.camera);
      if (file == null) {
        return;
      }
      await _addPickedImages(<XFile>[file]);
    } on Object catch (error) {
      await _showError('Could not capture image', error);
    }
  }

  Future<void> _addPickedImages(Iterable<XFile> files) async {
    final List<String> rejected = <String>[];
    final List<_PendingLocalFile> accepted = <_PendingLocalFile>[];
    for (final XFile file in files) {
      final String path = file.path.trim();
      if (path.isEmpty) {
        continue;
      }
      final String name = p.basename(path);
      List<int>? header;
      if (!rfiValidationAllowedSiteImageName(name) &&
          rfiValidationFileExtension(name).isEmpty) {
        header = await File(path)
            .openRead(0, 8)
            .fold<List<int>>(
              <int>[],
              (List<int> previous, List<int> chunk) => previous..addAll(chunk),
            );
      }
      if (!rfiValidationAllowedSiteImagePick(
        name: name,
        mimeType: file.mimeType,
        bytes: header,
      )) {
        rejected.add(name);
        continue;
      }
      accepted.add(
        _PendingLocalFile(path: path, bytes: await File(path).length()),
      );
    }
    if (accepted.isNotEmpty && mounted) {
      setState(() => _pendingImages.addAll(accepted));
    }
    if (rejected.isNotEmpty && mounted) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Unsupported image',
        message:
            '$rfiValidationUnsupportedSiteImageMessage Skipped: ${rejected.join(', ')}',
      );
    }
  }

  Future<void> _pickFiles() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: rfiValidationSupportFileExtensions,
      );
      if (result == null) {
        return;
      }
      final List<String> rejected = <String>[];
      final List<_PendingLocalFile> accepted = <_PendingLocalFile>[];
      for (final PlatformFile file in result.files) {
        final String? path = file.path;
        if (path == null || path.trim().isEmpty) {
          continue;
        }
        final String name = file.name.trim().isNotEmpty
            ? file.name
            : p.basename(path);
        if (!rfiValidationAllowedSupportFileName(name)) {
          rejected.add(name);
          continue;
        }
        accepted.add(
          _PendingLocalFile(
            path: path,
            bytes: file.size > 0 ? file.size : await File(path).length(),
          ),
        );
      }
      if (accepted.isNotEmpty && mounted) {
        setState(() => _pendingFiles.addAll(accepted));
      }
      if (rejected.isNotEmpty && mounted) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.warning,
          title: 'Unsupported file',
          message:
              '$rfiValidationUnsupportedSupportFileMessage Skipped: ${rejected.join(', ')}',
        );
      }
    } on Object catch (error) {
      await _showError('Could not pick files', error);
    }
  }

  Future<void> _uploadImages() async {
    if (ref.read(offlineModeProvider)) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Offline',
        message:
            'Photos stay on this phone with the draft until "Upload field/site data to Server".',
      );
      return;
    }
    final String? validationId = _validationId;
    final String? rfiId = _rfiId;
    if (_pendingImages.isEmpty || validationId == null || rfiId == null) {
      if ((validationId == null || rfiId == null) && mounted) {
        await AppDialog.show(
          context,
          variant: AppDialogVariant.info,
          title: 'Upload',
          message: 'This RFI is missing a validation id or RFI id.',
        );
      }
      return;
    }
    await _runUpload(() {
      return ref
          .read(rfiValidationRemoteDataSourceProvider)
          .uploadSiteImages(
            validationId: validationId,
            rfiId: rfiId,
            filePaths: _pendingImages
                .map((_PendingLocalFile file) => file.path)
                .toList(growable: false),
            onSendProgress: _onProgress,
          );
    }, onSuccess: () => _pendingImages.clear());
  }

  Future<void> _uploadFiles() async {
    if (ref.read(offlineModeProvider)) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Offline',
        message:
            'Files stay on this phone with the draft until "Upload field/site data to Server".',
      );
      return;
    }
    final String description = _fileDescription.text.trim();
    if (_pendingFiles.isEmpty) {
      return;
    }
    if (description.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Description required',
        message: 'Enter a description before uploading supporting files.',
      );
      return;
    }
    final String? validationId = _validationId;
    final String? rfiId = _rfiId;
    if (validationId == null || rfiId == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Upload',
        message: 'This RFI is missing a validation id or RFI id.',
      );
      return;
    }
    await _runUpload(
      () {
        return ref
            .read(rfiValidationRemoteDataSourceProvider)
            .uploadSupportFiles(
              validationId: validationId,
              rfiId: rfiId,
              filePaths: _pendingFiles
                  .map((_PendingLocalFile file) => file.path)
                  .toList(growable: false),
              description: description,
              onSendProgress: _onProgress,
            );
      },
      onSuccess: () {
        _pendingFiles.clear();
        _fileDescription.clear();
      },
    );
  }

  void _onProgress(int sent, int total) {
    if (!mounted || total <= 0) {
      return;
    }
    setState(() => _uploadProgress = sent / total);
  }

  Future<void> _runUpload(
    Future<String> Function() upload, {
    required VoidCallback onSuccess,
  }) async {
    setState(() {
      _busy = true;
      _uploadProgress = 0;
    });
    try {
      final String message = await upload();
      if (!mounted) {
        return;
      }
      onSuccess();
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Uploaded',
        message: message,
      );
      if (mounted) {
        await _load();
      }
    } on Object catch (error) {
      await _showError('Upload failed', error);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Future<void> _deleteSiteImage(RfiValidationSiteImage image) async {
    if (image.id.isEmpty) {
      return;
    }
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Delete site image',
      message: 'Delete this site image? This cannot be undone.',
      primaryLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _runDelete(
      () => ref
          .read(rfiValidationRemoteDataSourceProvider)
          .deleteSiteImage(image.id),
    );
  }

  Future<void> _deleteFile(RfiValidationSupportFile file) async {
    if (file.id.isEmpty) {
      return;
    }
    final bool confirmed = await AppDialog.confirm(
      context,
      title: 'Delete file',
      message: 'Delete this supporting file? This cannot be undone.',
      primaryLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _runDelete(
      () => ref
          .read(rfiValidationRemoteDataSourceProvider)
          .deleteSupportFile(file.id),
    );
  }

  Future<void> _runDelete(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final String message = await action();
      if (!mounted) {
        return;
      }
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Deleted',
        message: message,
      );
      if (mounted) {
        await _load();
      }
    } on Object catch (error) {
      await _showError('Delete failed', error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openSiteImage(RfiValidationSiteImage image) async {
    if (image.id.isEmpty) {
      return;
    }
    try {
      final Uint8List bytes = await ref.read(
        rfiValidationSiteImageBytesProvider(image.id).future,
      );
      if (!mounted) {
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
    } on Object catch (error) {
      await _showError('Could not open image', error);
    }
  }

  Future<void> _openFile(RfiValidationSupportFile file) async {
    if (file.id.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    try {
      final Uint8List bytes = await ref
          .read(rfiValidationRemoteDataSourceProvider)
          .viewFile(file.id);
      if (!mounted) {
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
      final String name = file.fileName.trim().isEmpty
          ? 'validation-file.bin'
          : file.fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final File out = File('${directory.path}/$name');
      await out.writeAsBytes(bytes, flush: true);
      if (!mounted) {
        return;
      }
      final Size size = MediaQuery.sizeOf(context);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(out.path, name: name)],
          sharePositionOrigin: Rect.fromCenter(
            center: Offset(size.width / 2, size.height / 2),
            width: 2,
            height: 2,
          ),
        ),
      );
    } on Object catch (error) {
      await _showError('Could not open file', error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _decide(RfiValidationDecision decision) async {
    if (!_canDecide || _busy) {
      return;
    }
    if (_hasPendingUploads && !ref.read(offlineModeProvider)) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Upload pending',
        message:
            'Upload or remove selected images and files before submitting.',
      );
      return;
    }
    if (!rfiValidationRemarkChosen(_remarks)) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Remarks required',
        message: 'Select remarks before you continue.',
      );
      return;
    }
    if (rfiValidationCommentRequired(decision) &&
        _comment.text.trim().isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Comment required',
        message: 'Enter a comment before you ${decision.label.toLowerCase()}.',
      );
      return;
    }
    final Map<String, String>? fields = rfiValidationFormFields(
      row: widget.row,
      remarks: _remarks,
      comment: _comment.text,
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
          ? 'Save this decision on the phone? It is not validated until "Upload field/site data to Server".'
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
    setState(() => _busy = true);
    try {
      if (ref.read(offlineModeProvider)) {
        await _saveValidationDraft(
          fields,
          photos: _pendingImages
              .map((_PendingLocalFile file) => file.path)
              .toList(growable: false),
        );
        if (!mounted) {
          return;
        }
        await AppDialog.show(
          context,
          variant: AppDialogVariant.success,
          title: 'Draft',
          message: 'Saved on this phone. This RFI is not validated yet.',
        );
        if (!mounted) {
          return;
        }
        Navigator.of(context).pop(true);
        return;
      }
      final String message = await ref
          .read(rfiValidationControllerProvider.notifier)
          .submit(fields);
      await _markValidationSynced(message);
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
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      await _showError('Validation failed', error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _saveValidationDraft(
    Map<String, String> fields, {
    List<String> photos = const <String>[],
  }) async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    final String serverRfiId = widget.row.longRfiId ?? '';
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
      expectedStatus: widget.row.status,
      payloadJson: jsonEncode(<String, dynamic>{
        'fields': fields,
        'photos': stored,
        'expectedStatus': widget.row.status,
      }),
      state: 'draft',
      serverMessage: null,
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

  Future<void> _markValidationSynced(String message) async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    final String serverRfiId = widget.row.longRfiId ?? '';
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

  Future<void> _showError(String title, Object error) async {
    if (!mounted) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: title,
      message: _detailsFailureMessage(error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Validate RFI'),
        leading: IconButton(
          tooltip: 'Close',
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          icon: const Icon(Icons.close),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: _loading || _busy),
          if (_uploadProgress != null)
            LinearProgressIndicator(value: _uploadProgress, minHeight: 3),
          Expanded(child: _body(context)),
          if (_canDecide && _details != null) _decisionBar(context),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading && _details == null) {
      return const AppFullscreenLoader();
    }
    if (_error != null && _details == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _detailsFailureMessage(_error!),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    final RfiValidationDetails details =
        _details ??
        RfiValidationDetails(
          rfiNumber: widget.row.stringRfiId ?? '',
          rfiCategory: widget.row.rfiCategory ?? '',
          projectName: widget.row.projectName ?? '',
          contractName: widget.row.contractName ?? '',
          rfiReOpened: widget.row.isRfiReOpened,
          reopenReason: '',
          siteImages: const <RfiValidationSiteImage>[],
          files: const <RfiValidationSupportFile>[],
        );
    final String rfiNumber = details.rfiNumber.isNotEmpty
        ? details.rfiNumber
        : (widget.row.stringRfiId ?? '');
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      children: <Widget>[
        _kv('RFI Number', rfiNumber),
        _kv(
          'Category',
          details.rfiCategory.isNotEmpty
              ? details.rfiCategory
              : (widget.row.rfiCategory ?? ''),
        ),
        _kv(
          'Project',
          details.projectName.isNotEmpty
              ? details.projectName
              : (widget.row.projectName ?? ''),
        ),
        _kv(
          'Contract',
          details.contractName.isNotEmpty
              ? details.contractName
              : (widget.row.contractName ?? ''),
        ),
        if (details.rfiReOpened || widget.row.isRfiReOpened) ...<Widget>[
          const SizedBox(height: 4),
          const Align(
            alignment: Alignment.centerLeft,
            child: _RfiReopenedInfoLabel(),
          ),
          const SizedBox(height: 6),
          _kv(
            'Reopen Reason',
            details.reopenReason.trim().isEmpty ? '-' : details.reopenReason,
          ),
        ],
        const SizedBox(height: 8),
        _sectionTitle('Site Images', count: details.siteImages.length),
        if (_canDecide)
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Choose Images'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickCamera,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Use Camera'),
                ),
              ),
            ],
          ),
        if (_pendingImages.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          _pendingHeader(
            rfiValidationPendingCountLabel(
              count: _pendingImages.length,
              images: true,
            ),
            onClear: () => setState(_pendingImages.clear),
          ),
          for (int i = 0; i < _pendingImages.length; i++) _pendingImageRow(i),
          _pendingFooter(
            actionLabel: rfiValidationUploadActionLabel(
              count: _pendingImages.length,
              images: true,
            ),
            onUpload: _uploadImages,
          ),
        ],
        const SizedBox(height: 8),
        if (details.siteImages.isEmpty)
          Text(
            'No site images uploaded yet.',
            style: TextStyle(color: AppPalette.of(context).mutedText),
          )
        else
          for (final RfiValidationSiteImage image in details.siteImages)
            _serverImageRow(image),
        const SizedBox(height: 12),
        _sectionTitle('File Attachments', count: details.files.length),
        if (_canDecide)
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickFiles,
            icon: const Icon(Icons.attach_file, size: 18),
            label: const Text('Choose Files'),
          ),
        if (_pendingFiles.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          _pendingHeader(
            rfiValidationPendingCountLabel(
              count: _pendingFiles.length,
              images: false,
            ),
            onClear: () => setState(() {
              _pendingFiles.clear();
              _fileDescription.clear();
            }),
          ),
          for (int i = 0; i < _pendingFiles.length; i++) _pendingFileRow(i),
          if (_canDecide) ...<Widget>[
            const SizedBox(height: 6),
            TextField(
              controller: _fileDescription,
              enabled: !_busy,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description *',
                hintText: 'Briefly describe these files',
                isDense: true,
              ),
            ),
          ],
          _pendingFooter(
            actionLabel: rfiValidationUploadActionLabel(
              count: _pendingFiles.length,
              images: false,
            ),
            onUpload: _uploadFiles,
          ),
        ],
        const SizedBox(height: 8),
        if (details.files.isEmpty)
          Text(
            'No file attachments uploaded yet.',
            style: TextStyle(color: AppPalette.of(context).mutedText),
          )
        else
          for (final RfiValidationSupportFile file in details.files)
            _serverFileRow(file),
        if (_canDecide) ...<Widget>[
          const SizedBox(height: 12),
          _sectionTitle('Decision'),
          DropdownButtonFormField<String>(
            key: ValueKey<String>(_remarks),
            initialValue: rfiValidationRemarkOptions.contains(_remarks)
                ? _remarks
                : rfiValidationRemarkPlaceholder,
            items: <DropdownMenuItem<String>>[
              for (final String option in rfiValidationRemarkOptions)
                DropdownMenuItem<String>(value: option, child: Text(option)),
            ],
            onChanged: _busy
                ? null
                : (String? value) {
                    if (value == null) {
                      return;
                    }
                    setState(() => _remarks = value);
                  },
            decoration: const InputDecoration(
              labelText: 'Remarks *',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: rfiValidationCommentMaxLength,
            decoration: const InputDecoration(
              labelText: 'Comment',
              hintText: 'Required for Reject and Rectify',
              isDense: true,
            ),
          ),
        ],
      ],
    );
  }

  Widget _decisionBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          children: <Widget>[
            for (
              int i = 0;
              i < rfiValidationDecisions(widget.row.status).length;
              i++
            ) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _decisionColor(
                      context,
                      rfiValidationDecisions(widget.row.status)[i],
                    ),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: _busy
                      ? null
                      : () => _decide(
                          rfiValidationDecisions(widget.row.status)[i],
                        ),
                  child: Text(
                    rfiValidationDecisions(widget.row.status)[i].label,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, {int? count}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (count != null) ...<Widget>[
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppPalette.of(context).mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pendingHeader(String label, {required VoidCallback onClear}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : onClear,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
  }

  Widget _pendingFooter({
    required String actionLabel,
    required VoidCallback onUpload,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'Not saved until you upload.',
              style: TextStyle(
                fontSize: 11,
                color: AppPalette.of(context).mutedText,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF198754),
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 36),
            ),
            onPressed: _busy ? null : onUpload,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppPalette.of(context).mutedText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendingImageRow(int index) {
    final _PendingLocalFile file = _pendingImages[index];
    return _uploadRow(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(
          File(file.path),
          width: 40,
          height: 40,
          fit: BoxFit.cover,
        ),
      ),
      badge: 'IMG',
      name: p.basename(file.path),
      meta: rfiValidationFileSizeLabel(file.bytes),
      actions: <Widget>[
        _rowButton(
          label: 'Remove',
          fill: AppTheme.railwayRed,
          onPressed: _busy
              ? null
              : () => setState(() => _pendingImages.removeAt(index)),
        ),
      ],
    );
  }

  Widget _pendingFileRow(int index) {
    final _PendingLocalFile file = _pendingFiles[index];
    final String name = p.basename(file.path);
    return _uploadRow(
      badge: rfiValidationFileTypeBadge(name),
      name: name,
      meta: rfiValidationFileSizeLabel(file.bytes),
      actions: <Widget>[
        _rowButton(
          label: 'Remove',
          fill: AppTheme.railwayRed,
          onPressed: _busy
              ? null
              : () => setState(() => _pendingFiles.removeAt(index)),
        ),
      ],
    );
  }

  Widget _serverImageRow(RfiValidationSiteImage image) {
    return _uploadRow(
      leading: _ValidationIdThumb(
        image: image,
        onOpen: () => _openSiteImage(image),
      ),
      badge: 'IMG',
      name: image.fileName.isEmpty ? 'Image' : image.fileName,
      meta: rfiValidationUploadMeta(
        uploadedBy: image.uploadedBy,
        uploadedAt: image.uploadedAt,
      ),
      actions: <Widget>[
        _rowButton(
          label: 'View',
          fill: AppTheme.brandPrimary,
          onPressed: _busy || image.id.isEmpty
              ? null
              : () => _openSiteImage(image),
        ),
        if (_canDecide && image.id.isNotEmpty)
          _rowButton(
            label: 'Delete',
            fill: AppTheme.railwayRed,
            onPressed: _busy ? null : () => _deleteSiteImage(image),
          ),
      ],
    );
  }

  Widget _serverFileRow(RfiValidationSupportFile file) {
    return _uploadRow(
      badge: rfiValidationFileTypeBadge(file.fileName),
      name: file.fileName.isEmpty ? 'File' : file.fileName,
      description: file.description,
      meta: rfiValidationUploadMeta(
        uploadedBy: file.uploadedBy,
        uploadedAt: file.uploadedAt,
      ),
      actions: <Widget>[
        _rowButton(
          label: 'View',
          fill: AppTheme.brandPrimary,
          onPressed: _busy || file.id.isEmpty ? null : () => _openFile(file),
        ),
        if (_canDecide && file.id.isNotEmpty)
          _rowButton(
            label: 'Delete',
            fill: AppTheme.railwayRed,
            onPressed: _busy ? null : () => _deleteFile(file),
          ),
      ],
    );
  }

  Widget _uploadRow({
    Widget? leading,
    required String badge,
    required String name,
    String description = '',
    String meta = '',
    required List<Widget> actions,
  }) {
    final AppPalette palette = AppPalette.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.fieldFill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading,
                const SizedBox(width: 8),
              ],
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: _TypeBadge(label: badge),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (description.trim().isNotEmpty)
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.mutedText,
                        ),
                      ),
                    if (meta.trim().isNotEmpty)
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.mutedText,
                        ),
                      ),
                    if (actions.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: actions,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rowButton({
    required String label,
    required Color fill,
    required VoidCallback? onPressed,
  }) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: Colors.white,
        disabledBackgroundColor: fill.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(0, 28),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class _PendingLocalFile {
  const _PendingLocalFile({required this.path, required this.bytes});

  final String path;
  final int bytes;
}

class _RfiReopenedInfoLabel extends StatelessWidget {
  const _RfiReopenedInfoLabel();

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color accent = isDark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFB45309);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        border: Border.all(color: accent.withValues(alpha: 0.28), width: 0.75),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'RFI REOPENED',
        style: TextStyle(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          height: 1.1,
          letterSpacing: 0.35,
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final Color accent = AppTheme.brandAccentOnSurface(brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.softMetricFill(
          brightness,
          lightFill: const Color(0xFFD6E4F5),
          accent: accent,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppTheme.softMetricForeground(
            brightness,
            lightForeground: AppTheme.brandPrimary,
            darkForeground: accent,
          ),
        ),
      ),
    );
  }
}

class _ValidationIdThumb extends ConsumerWidget {
  const _ValidationIdThumb({required this.image, required this.onOpen});

  final RfiValidationSiteImage image;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    Widget content;
    if (image.id.isEmpty) {
      content = Center(
        child: Icon(Icons.image_outlined, color: scheme.onSurfaceVariant),
      );
    } else {
      final AsyncValue<Uint8List> async = ref.watch(
        rfiValidationSiteImageBytesProvider(image.id),
      );
      final Uint8List? bytes =
          async.hasValue && RfiStoredFile.looksLikeImage(async.requireValue)
          ? async.requireValue
          : null;
      content = async.isLoading
          ? const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : bytes != null
          ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
          : Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: scheme.onSurfaceVariant,
              ),
            );
    }
    return InkWell(
      onTap: image.id.isEmpty ? null : onOpen,
      child: Container(
        width: 40,
        height: 40,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: content,
      ),
    );
  }
}

String _detailsFailureMessage(Object error) {
  if (error is String) {
    return error;
  }
  if (error is StateError) {
    return error.message;
  }
  if (error is DioException) {
    final Object? data = error.response?.data;
    if (data is String) {
      final String text = data.trim();
      if (text.isNotEmpty && !text.startsWith('<')) {
        return text;
      }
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
    return userFriendlyErrorMessage(error);
  }
  return error.toString();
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

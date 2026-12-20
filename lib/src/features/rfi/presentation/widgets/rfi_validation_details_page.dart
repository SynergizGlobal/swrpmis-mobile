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
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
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
  final List<String> _pendingImages = <String>[];
  final List<String> _pendingFiles = <String>[];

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
      await _addPickedImages(files.map((XFile file) => file.path));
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
      await _addPickedImages(<String>[file.path]);
    } on Object catch (error) {
      await _showError('Could not capture image', error);
    }
  }

  Future<void> _addPickedImages(Iterable<String> paths) async {
    final List<String> rejected = <String>[];
    final List<String> accepted = <String>[];
    for (final String path in paths) {
      if (path.trim().isEmpty) {
        continue;
      }
      if (!rfiValidationAllowedSiteImageName(p.basename(path))) {
        rejected.add(p.basename(path));
        continue;
      }
      accepted.add(path);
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
            'Site images must be JPG, JPEG, or PNG. Skipped: ${rejected.join(', ')}',
      );
    }
  }

  Future<void> _pickFiles() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
      );
      if (result == null) {
        return;
      }
      final List<String> paths = result.files
          .map((PlatformFile file) => file.path)
          .whereType<String>()
          .where((String path) => path.trim().isNotEmpty)
          .toList(growable: false);
      if (paths.isEmpty || !mounted) {
        return;
      }
      setState(() => _pendingFiles.addAll(paths));
    } on Object catch (error) {
      await _showError('Could not pick files', error);
    }
  }

  Future<void> _uploadImages() async {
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
            filePaths: List<String>.from(_pendingImages),
            onSendProgress: _onProgress,
          );
    }, onSuccess: () => _pendingImages.clear());
  }

  Future<void> _uploadFiles() async {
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
              filePaths: List<String>.from(_pendingFiles),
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
    if (_hasPendingUploads) {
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
    final bool confirmed = await AppDialog.confirm(
      context,
      title: decision.label,
      message: switch (decision) {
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
      final String message = await ref
          .read(rfiValidationControllerProvider.notifier)
          .submit(fields);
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
        title: const Text('RFI Validation'),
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
          _kv('Reopened', 'Yes'),
          if (details.reopenReason.isNotEmpty)
            _kv('Reopen reason', details.reopenReason),
        ],
        const SizedBox(height: 8),
        _sectionTitle('Site Images'),
        if (_canDecide)
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickCamera,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Camera'),
                ),
              ),
            ],
          ),
        if (_pendingImages.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < _pendingImages.length; i++)
                _localThumb(_pendingImages[i], i),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _uploadImages,
            child: const Text('Upload images'),
          ),
        ],
        const SizedBox(height: 8),
        if (details.siteImages.isEmpty)
          Text(
            'No site images uploaded.',
            style: TextStyle(color: AppPalette.of(context).mutedText),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < details.siteImages.length; i++)
                _serverThumb(details.siteImages[i], i + 1),
            ],
          ),
        const SizedBox(height: 12),
        _sectionTitle('Supporting Files'),
        if (_canDecide) ...<Widget>[
          TextField(
            controller: _fileDescription,
            enabled: !_busy,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Description *',
              hintText: 'Required for file upload',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickFiles,
            icon: const Icon(Icons.attach_file, size: 18),
            label: const Text('Choose files'),
          ),
        ],
        if (_pendingFiles.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          for (int i = 0; i < _pendingFiles.length; i++) _pendingFileRow(i),
          FilledButton(
            onPressed: _busy ? null : _uploadFiles,
            child: const Text('Upload files'),
          ),
        ],
        const SizedBox(height: 8),
        if (details.files.isEmpty)
          Text(
            'No supporting files uploaded.',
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

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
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

  Widget _localThumb(String path, int index) {
    return Stack(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            File(path),
            width: 72,
            height: 72,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: InkWell(
            onTap: _busy
                ? null
                : () => setState(() => _pendingImages.removeAt(index)),
            child: const CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFFC1121F),
              child: Icon(Icons.close, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _serverThumb(RfiValidationSiteImage image, int index) {
    return _ValidationIdThumb(
      image: image,
      index: index,
      onOpen: () => _openSiteImage(image),
      onDelete: _canDecide && image.id.isNotEmpty
          ? () => _deleteSiteImage(image)
          : null,
    );
  }

  Widget _pendingFileRow(int index) {
    final String name = p.basename(_pendingFiles[index]);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: 'Remove',
        onPressed: _busy
            ? null
            : () => setState(() => _pendingFiles.removeAt(index)),
        icon: const Icon(Icons.close, size: 18),
      ),
    );
  }

  Widget _serverFileRow(RfiValidationSupportFile file) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(
        file.fileName.isEmpty ? 'File' : file.fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: file.description.isEmpty ? null : Text(file.description),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: 'Open',
            onPressed: _busy || file.id.isEmpty ? null : () => _openFile(file),
            icon: const Icon(Icons.open_in_new, size: 20),
          ),
          if (_canDecide && file.id.isNotEmpty)
            IconButton(
              tooltip: 'Delete',
              onPressed: _busy ? null : () => _deleteFile(file),
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
        ],
      ),
    );
  }
}

class _ValidationIdThumb extends ConsumerWidget {
  const _ValidationIdThumb({
    required this.image,
    required this.index,
    required this.onOpen,
    this.onDelete,
  });

  final RfiValidationSiteImage image;
  final int index;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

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
                width: 18,
                height: 18,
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
    final Widget thumb = InkWell(
      onTap: image.id.isEmpty ? null : onOpen,
      child: Container(
        width: 72,
        height: 72,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: content,
      ),
    );
    if (onDelete == null) {
      return thumb;
    }
    return Stack(
      children: <Widget>[
        thumb,
        Positioned(
          top: 2,
          right: 2,
          child: InkWell(
            onTap: onDelete,
            child: const CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFFC1121F),
              child: Icon(Icons.close, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

String _detailsFailureMessage(Object error) {
  if (error is String) {
    return error;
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

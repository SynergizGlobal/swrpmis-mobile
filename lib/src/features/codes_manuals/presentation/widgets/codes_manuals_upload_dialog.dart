import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/providers/codes_manuals_provider.dart';

Future<bool> showCodesManualsUploadDialog({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final bool? uploaded = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (BuildContext context) => const CodesManualsUploadDialog(),
  );
  return uploaded == true;
}

class CodesManualsUploadDialog extends ConsumerStatefulWidget {
  const CodesManualsUploadDialog({super.key});

  @override
  ConsumerState<CodesManualsUploadDialog> createState() =>
      _CodesManualsUploadDialogState();
}

class _CodesManualsUploadDialogState
    extends ConsumerState<CodesManualsUploadDialog> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _reference = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _discipline;
  String? _documentType;
  String? _filePath;
  String? _fileName;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final FilePickerResult? picked = await FilePicker.platform.pickFiles(
      // Match web: images, video, PDF, Excel, and other documents.
      type: FileType.any,
      withData: false,
    );
    if (picked == null || picked.files.isEmpty || !mounted) {
      return;
    }
    final PlatformFile file = picked.files.first;
    final String? path = file.path;
    if (path == null || path.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Upload',
        message: 'Could not read the selected file.',
      );
      return;
    }
    setState(() {
      _filePath = path;
      _fileName = file.name;
      _error = null;
    });
  }

  String _uploadErrorMessage(Object error) {
    if (error is StateError) {
      final String message = error.message.trim();
      if (message.isNotEmpty) {
        return message;
      }
    }
    if (error is DioException) {
      return userFriendlyErrorMessage(error);
    }
    return 'Upload failed. Please try again.';
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final String? discipline = _discipline;
    final String? documentType = _documentType;
    final String? filePath = _filePath;
    final String? fileName = _fileName;
    if (discipline == null ||
        documentType == null ||
        filePath == null ||
        fileName == null) {
      setState(() {
        _error = 'Please complete all fields and select a file.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(codesManualsControllerProvider.notifier).upload(
            CodesManualsUploadRequest(
              title: _title.text.trim(),
              referenceNumber: _reference.text.trim(),
              discipline: discipline,
              documentType: documentType,
              filePath: filePath,
              fileName: fileName,
            ),
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = _uploadErrorMessage(error);
        _submitting = false;
      });
    } finally {
      if (mounted && _submitting) {
        setState(() => _submitting = false);
      }
    }
  }

  static ButtonStyle _compactFilled(BuildContext context) {
    return FilledButton.styleFrom(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: const Size(0, AppTheme.fieldHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
  }

  static ButtonStyle _compactOutlined(BuildContext context) {
    return OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: const Size(0, AppTheme.fieldHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AppPalette palette = AppPalette.of(context);
    final double maxDialogHeight = MediaQuery.sizeOf(context).height * 0.85;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: maxDialogHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Material(
              color: colors.primary,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.cardRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Codes & Manuals File Upload',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      icon: Icon(Icons.close_rounded, color: colors.onPrimary),
                    ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      TextFormField(
                        controller: _title,
                        enabled: !_submitting,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          isDense: true,
                        ),
                        onChanged: (_) {
                          if (_error != null) {
                            setState(() => _error = null);
                          }
                        },
                        validator: (String? value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Title is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _reference,
                        enabled: !_submitting,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Reference Number',
                          isDense: true,
                        ),
                        onChanged: (_) {
                          if (_error != null) {
                            setState(() => _error = null);
                          }
                        },
                        validator: (String? value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Reference Number is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey<String>('discipline|$_discipline'),
                              initialValue: _discipline,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Discipline',
                                isDense: true,
                              ),
                              items: <DropdownMenuItem<String>>[
                                for (final String value
                                    in CodesManualsQuery.disciplines)
                                  DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value),
                                  ),
                              ],
                              onChanged: _submitting
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _discipline = value;
                                        _error = null;
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey<String>('docType|$_documentType'),
                              initialValue: _documentType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Document Type',
                                isDense: true,
                              ),
                              items: <DropdownMenuItem<String>>[
                                for (final String value
                                    in CodesManualsQuery.documentTypes)
                                  DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(
                                      value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _submitting
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _documentType = value;
                                        _error = null;
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.isEmpty) {
                                  return 'Required';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          FilledButton.icon(
                            style: _compactFilled(context),
                            onPressed: _submitting ? null : _pickFile,
                            icon: const Icon(Icons.upload_file_rounded, size: 18),
                            label: const Text('Upload File'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _fileName == null
                                  ? 'No file selected'
                                  : 'Selected file: $_fileName',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.mutedText),
                            ),
                          ),
                        ],
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colors.error,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  OutlinedButton(
                    style: _compactOutlined(context),
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('CANCEL'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: _compactFilled(context),
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const AppButtonLoader.navy(height: 16)
                        : const Text('UPLOAD'),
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

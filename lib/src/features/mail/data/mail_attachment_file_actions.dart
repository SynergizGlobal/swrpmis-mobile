import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/codes_manuals_file_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

Future<void> shareMailAttachmentFile({
  required Uint8List bytes,
  required String fileName,
  Rect? sharePositionOrigin,
}) async {
  final Directory directory = await getTemporaryDirectory();
  final String safe = _safeName(fileName);
  final File file = File('${directory.path}/$safe');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[
        XFile(
          file.path,
          name: safe,
          mimeType: _mimeFor(safe, bytes),
        ),
      ],
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}

String _safeName(String fileName) {
  final String safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return safe.isEmpty ? 'mail-attachment.bin' : safe;
}

String _mimeFor(String fileName, Uint8List bytes) {
  final String fromName = codesManualsMimeType(fileName);
  if (fromName != 'application/octet-stream') {
    return fromName;
  }
  if (RfiStoredFile.looksLikePdf(bytes)) {
    return 'application/pdf';
  }
  return fromName;
}
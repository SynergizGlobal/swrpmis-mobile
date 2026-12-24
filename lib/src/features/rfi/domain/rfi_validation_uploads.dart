import 'package:dio/dio.dart';
import 'package:swr_pmis_mobile/src/core/network/api_response_reader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_actions.dart';

/// Multipart field names for validation site-image / file upload.
/// Do not swap [rfiValidationMultipartValidationId] and
/// [rfiValidationMultipartRfiId].
const String rfiValidationMultipartValidationId = 'validationId';
const String rfiValidationMultipartRfiId = 'rfiId';
const String rfiValidationMultipartFiles = 'files';
const String rfiValidationMultipartDescription = 'description';

const List<String> rfiValidationSiteImageExtensions = <String>[
  'jpg',
  'jpeg',
  'png',
];

const List<String> rfiValidationSupportFileExtensions = <String>[
  'jpg',
  'jpeg',
  'png',
  'pdf',
];

const String rfiValidationUnsupportedSiteImageMessage =
    'Site images must be JPG, JPEG, or PNG.';

const String rfiValidationUnsupportedSupportFileMessage =
    'Supporting files must be JPEG, JPG, PNG, or PDF.';

const String rfiValidationSiteImagesUploadedMessage =
    'Validation site images uploaded successfully.';

const String rfiValidationFilesUploadedMessage =
    'Validation files uploaded successfully.';

const String rfiValidationSiteImageDeletedMessage =
    'Site image deleted successfully.';

const String rfiValidationFileDeletedMessage =
    'Validation file deleted successfully.';

/// List row `longRfiValidateId` is get-details / upload `validationId`.
String? rfiValidationUploadValidationId(
  RfiValidationRow row, {
  RfiValidationDetails? details,
}) {
  final String fromRow = row.longRfiValidateId?.toString() ?? '';
  if (fromRow.isNotEmpty) {
    return fromRow;
  }
  final String fromDetails = details?.validationId?.trim() ?? '';
  return fromDetails.isEmpty ? null : fromDetails;
}

/// List row `longRfiId` is upload `rfiId` (same value sent as `long_rfi_id`).
String? rfiValidationUploadRfiId(
  RfiValidationRow row, {
  RfiValidationDetails? details,
}) {
  final String fromRow = row.longRfiId?.trim() ?? '';
  if (fromRow.isNotEmpty) {
    return fromRow;
  }
  final String fromDetails = details?.rfiId?.trim() ?? '';
  return fromDetails.isEmpty ? null : fromDetails;
}

bool rfiValidationAllowedSiteImageName(String name) {
  return rfiValidationSiteImageExtensions.contains(
    rfiValidationFileExtension(name),
  );
}

bool rfiValidationAllowedSupportFileName(String name) {
  return rfiValidationSupportFileExtensions.contains(
    rfiValidationFileExtension(name),
  );
}

/// Camera captures sometimes omit an extension. Allow those when mime or
/// JPEG/PNG magic bytes confirm the photo; keep the name restriction otherwise.
bool rfiValidationAllowedSiteImagePick({
  required String name,
  String? mimeType,
  List<int>? bytes,
}) {
  if (rfiValidationAllowedSiteImageName(name)) {
    return true;
  }
  if (rfiValidationFileExtension(name).isNotEmpty) {
    return false;
  }
  final String mime = (mimeType ?? '').trim().toLowerCase();
  if (mime == 'image/jpeg' || mime == 'image/jpg' || mime == 'image/png') {
    return true;
  }
  return bytes != null && RfiStoredFile.looksLikeImage(bytes);
}

String rfiValidationFileExtension(String name) {
  final String lower = name.trim().toLowerCase();
  final int dot = lower.lastIndexOf('.');
  if (dot < 0 || dot == lower.length - 1) {
    return '';
  }
  return lower.substring(dot + 1);
}

String rfiValidationFileTypeBadge(String name, {bool siteImage = false}) {
  if (siteImage) {
    return 'IMG';
  }
  return switch (rfiValidationFileExtension(name)) {
    'pdf' => 'PDF',
    'png' => 'PNG',
    'jpg' || 'jpeg' => 'JPEG',
    _ => 'FILE',
  };
}

String rfiValidationFileSizeLabel(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String rfiValidationPendingCountLabel({
  required int count,
  required bool images,
}) {
  if (images) {
    return count == 1
        ? '1 image ready to upload'
        : '$count images ready to upload';
  }
  return count == 1 ? '1 file ready to upload' : '$count files ready to upload';
}

String rfiValidationUploadActionLabel({
  required int count,
  required bool images,
}) {
  if (images) {
    return count == 1 ? 'Upload 1 Image' : 'Upload $count Images';
  }
  return count == 1 ? 'Upload 1 File' : 'Upload $count Files';
}

String rfiValidationSiteImageUploadName(String pathName, List<int> bytes) {
  if (rfiValidationAllowedSiteImageName(pathName)) {
    return pathName;
  }
  if (pathName.trim().isEmpty ||
      rfiValidationFileExtension(pathName).isNotEmpty) {
    return pathName;
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return '$pathName.png';
  }
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    return '$pathName.jpg';
  }
  return pathName;
}

/// HTTP 200 with `success: false` is a failed upload/delete.
String rfiValidationMutationMessage(dynamic data, {required String fallback}) {
  final dynamic normalized = normalizeApiBody(data);
  if (normalized is Map) {
    final Object? success = normalized['success'] ?? normalized['Success'];
    final bool failed =
        success == false ||
        (success is String && success.trim().toLowerCase() == 'false');
    if (failed) {
      throw StateError(
        messageFromBody(normalized, fallback: 'Request failed.'),
      );
    }
  }
  return messageFromBody(data, fallback: fallback);
}

bool rfiValidationCommentRequired(RfiValidationDecision decision) {
  return decision == RfiValidationDecision.reject ||
      decision == RfiValidationDecision.rectify;
}

bool rfiValidationHasPendingUploads({
  required int pendingImageCount,
  required int pendingFileCount,
}) {
  return pendingImageCount > 0 || pendingFileCount > 0;
}

/// Builds multipart body. Repeated `files` parts keep the same field name.
FormData rfiValidationUploadFormData({
  required String validationId,
  required String rfiId,
  required List<MultipartFile> files,
  String? description,
}) {
  final FormData form = FormData();
  form.fields.add(
    MapEntry<String, String>(rfiValidationMultipartValidationId, validationId),
  );
  form.fields.add(MapEntry<String, String>(rfiValidationMultipartRfiId, rfiId));
  if (description != null) {
    form.fields.add(
      MapEntry<String, String>(rfiValidationMultipartDescription, description),
    );
  }
  for (final MultipartFile file in files) {
    form.files.add(
      MapEntry<String, MultipartFile>(rfiValidationMultipartFiles, file),
    );
  }
  return form;
}

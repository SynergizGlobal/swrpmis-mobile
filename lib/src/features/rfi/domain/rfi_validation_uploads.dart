import 'package:dio/dio.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';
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
  final String lower = name.trim().toLowerCase();
  final int dot = lower.lastIndexOf('.');
  if (dot < 0 || dot == lower.length - 1) {
    return false;
  }
  return rfiValidationSiteImageExtensions.contains(lower.substring(dot + 1));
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

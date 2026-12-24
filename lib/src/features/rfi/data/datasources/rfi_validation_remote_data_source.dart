import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_catalog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_filter.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_uploads.dart';

final rfiValidationRemoteDataSourceProvider =
    Provider<RfiValidationRemoteDataSource>((ref) {
      return RfiValidationRemoteDataSource(ref.watch(dioProvider));
    });

class RfiValidationRemoteDataSource {
  RfiValidationRemoteDataSource(this._dio);

  final Dio _dio;

  Future<RfiValidationCatalog> fetch(RfiValidationFilter filter) async {
    final Map<String, dynamic> body = filter.toJson();
    final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
      _projectTypes(),
      _projectList(),
      _validationAccess(),
      _post(ApiConstants.validationFilterCategoryPath, body),
      _post(ApiConstants.validationFilterProjectPath, body),
      _post(ApiConstants.validationFilterContractPath, body),
      _post(ApiConstants.validationListPath, body),
    ]);
    return RfiValidationCatalog.fromResponses(
      projectList: results[1],
      access: results[2],
      categories: results[3],
      projects: results[4],
      contracts: results[5],
      validations: results[6],
    );
  }

  /// Server returns HTTP 200 with plain text (`RFI validated successfully.`)
  /// or an empty body; use plain so Dio does not fail JSON-decoding null.
  Future<String> validate(Map<String, String> fields) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.validationValidatePath,
      data: FormData.fromMap(fields),
      options: Options(responseType: ResponseType.plain),
    );
    return rfiValidationSuccessMessage(response.data);
  }

  Future<RfiValidationReport> fetchReportDetail({
    required String longRfiId,
    required String validationId,
  }) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.getRfiReportDetailPath(longRfiId, validationId),
    );
    final Object? data = response.data;
    if (data is Map) {
      return RfiValidationReport.fromJson(Map<String, dynamic>.from(data));
    }
    throw StateError('No inspection details found.');
  }

  /// Selfies, site images, and enclosure PDFs (absolute server paths).
  Future<Uint8List> previewStoredFile(String filepath) async {
    final Response<List<int>> response = await _dio.get<List<int>>(
      ApiConstants.validationPreviewFilesPath,
      queryParameters: <String, dynamic>{'filepath': filepath},
      options: Options(responseType: ResponseType.bytes),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('File is empty.');
    }
    return Uint8List.fromList(data);
  }

  /// Attached documents: `dir=attachment` (and support docs when needed).
  Future<Uint8List> previewNamedFile({
    required String fileName,
    String dir = 'attachment',
  }) async {
    final Response<List<int>> response = await _dio.get<List<int>>(
      ApiConstants.rfiLogAttachmentFilePath,
      queryParameters: <String, dynamic>{'fileName': fileName, 'dir': dir},
      options: Options(responseType: ResponseType.bytes),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('File is empty.');
    }
    return Uint8List.fromList(data);
  }

  Future<RfiValidationDetails> fetchDetails(String validationId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.validationGetDetailsPath,
      queryParameters: <String, dynamic>{
        rfiValidationMultipartValidationId: validationId,
      },
    );
    return RfiValidationDetails.fromResponse(response.data);
  }

  Future<String> uploadSiteImages({
    required String validationId,
    required String rfiId,
    required List<String> filePaths,
    ProgressCallback? onSendProgress,
  }) {
    return _uploadFiles(
      path: ApiConstants.validationUploadSiteImgPath,
      validationId: validationId,
      rfiId: rfiId,
      filePaths: filePaths,
      fallback: rfiValidationSiteImagesUploadedMessage,
      onSendProgress: onSendProgress,
    );
  }

  Future<String> uploadSupportFiles({
    required String validationId,
    required String rfiId,
    required List<String> filePaths,
    required String description,
    ProgressCallback? onSendProgress,
  }) {
    return _uploadFiles(
      path: ApiConstants.validationUploadFilePath,
      validationId: validationId,
      rfiId: rfiId,
      filePaths: filePaths,
      description: description,
      fallback: rfiValidationFilesUploadedMessage,
      onSendProgress: onSendProgress,
    );
  }

  Future<Uint8List> viewSiteImage(String id) {
    return _viewBytes(ApiConstants.validationViewSiteImagePath, id);
  }

  Future<Uint8List> viewFile(String id) {
    return _viewBytes(ApiConstants.validationViewFilePath, id);
  }

  Future<String> deleteSiteImage(String id) {
    return _deleteById(
      ApiConstants.validationSiteImgDeletePath,
      id,
      fallback: rfiValidationSiteImageDeletedMessage,
    );
  }

  Future<String> deleteSupportFile(String id) {
    return _deleteById(
      ApiConstants.validationFileDeletePath,
      id,
      fallback: rfiValidationFileDeletedMessage,
    );
  }

  Future<String> _uploadFiles({
    required String path,
    required String validationId,
    required String rfiId,
    required List<String> filePaths,
    String? description,
    required String fallback,
    ProgressCallback? onSendProgress,
  }) async {
    final List<MultipartFile> files = <MultipartFile>[];
    for (final String filePath in filePaths) {
      String filename = p.basename(filePath);
      if (!rfiValidationAllowedSiteImageName(filename) &&
          rfiValidationFileExtension(filename).isEmpty) {
        final RandomAccessFile raf = await File(filePath).open();
        try {
          filename = rfiValidationSiteImageUploadName(
            filename,
            await raf.read(8),
          );
        } finally {
          await raf.close();
        }
      }
      files.add(await MultipartFile.fromFile(filePath, filename: filename));
    }
    final Response<dynamic> response = await _dio.post<dynamic>(
      path,
      data: rfiValidationUploadFormData(
        validationId: validationId,
        rfiId: rfiId,
        files: files,
        description: description,
      ),
      onSendProgress: onSendProgress,
      options: Options(responseType: ResponseType.plain),
    );
    return rfiValidationMutationMessage(response.data, fallback: fallback);
  }

  Future<Uint8List> _viewBytes(String path, String id) async {
    final Response<List<int>> response = await _dio.get<List<int>>(
      path,
      queryParameters: <String, dynamic>{'id': id},
      options: Options(responseType: ResponseType.bytes),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('File is empty.');
    }
    return Uint8List.fromList(data);
  }

  Future<String> _deleteById(
    String path,
    String id, {
    required String fallback,
  }) async {
    final Response<dynamic> response = await _dio.delete<dynamic>(
      path,
      queryParameters: <String, dynamic>{'id': id},
      options: Options(responseType: ResponseType.plain),
    );
    return rfiValidationMutationMessage(response.data, fallback: fallback);
  }

  Future<dynamic> _projectTypes() async {
    try {
      await _dio.get<dynamic>(ApiConstants.projectTypesPath);
    } on Object {
      return null;
    }
    return null;
  }

  Future<dynamic> _projectList() async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        ApiConstants.projectsListPath,
      );
      return response.data;
    } on Object {
      return const <dynamic>[];
    }
  }

  Future<dynamic> _validationAccess() async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        ApiConstants.validationAccessPath,
      );
      return response.data;
    } on Object {
      return const <String, dynamic>{'validator': false};
    }
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      path,
      data: body,
    );
    return response.data;
  }
}

const String rfiValidationDefaultSuccessMessage = 'RFI validated successfully.';

/// Validate answers with plain text (or empty); a JSON `message` is also
/// accepted in case the server wraps it later.
String rfiValidationSuccessMessage(dynamic data) {
  if (data is String && data.trim().isNotEmpty) {
    return data.trim();
  }
  if (data is Map) {
    final Object? message = data['message'] ?? data['msg'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }
  }
  return rfiValidationDefaultSuccessMessage;
}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/codes_manuals_file_actions.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_parse.dart';

final codesManualsRemoteDataSourceProvider =
    Provider<CodesManualsRemoteDataSource>((ref) {
      return CodesManualsRemoteDataSource(ref.watch(dioProvider));
    });

class CodesManualsRemoteDataSource {
  CodesManualsRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CodesManualsSnapshot> fetchList(CodesManualsQuery query) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.codesManualsPath,
      queryParameters: query.queryParameters(),
    );
    final dynamic body = response.data;
    final Map<String, dynamic>? root = body is Map<String, dynamic>
        ? body
        : body is Map
        ? Map<String, dynamic>.from(body)
        : null;
    if (root != null && root.containsKey('success') && root['success'] != true) {
      throw StateError(
        codesManualsApiMessage(root) ?? 'Failed to load references.',
      );
    }
    return parseCodesManualsList(body);
  }

  Future<CodesManualsUploadResult> upload(CodesManualsUploadRequest request) async {
    final String name = request.fileName.trim().isEmpty
        ? p.basename(request.filePath)
        : request.fileName.trim();
    final String mime = codesManualsMimeType(name);
    final FormData form = FormData.fromMap(<String, dynamic>{
      'title': request.title.trim(),
      'referenceNumber': request.referenceNumber.trim(),
      'discipline': request.discipline.trim(),
      'documentType': request.documentType.trim(),
      'file': await MultipartFile.fromFile(
        request.filePath,
        filename: name,
        contentType: DioMediaType.parse(mime),
      ),
    });
    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        ApiConstants.codesManualsUploadPath,
        data: form,
        // Let Dio set multipart boundary; only extend timeouts for large media.
        options: Options(
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      return parseCodesManualsUpload(response.data);
    } on DioException catch (error) {
      final String? apiMessage = codesManualsApiMessage(error.response?.data);
      if (apiMessage != null && apiMessage.isNotEmpty) {
        throw StateError(apiMessage);
      }
      rethrow;
    }
  }

  Future<({Uint8List bytes, String fileName})> fetchFile({
    required String id,
    required bool preview,
    String fallbackName = 'codes-manuals.pdf',
  }) async {
    final String trimmed = id.trim();
    if (trimmed.isEmpty) {
      throw StateError('File is not available.');
    }
    final String path = preview
        ? ApiConstants.codesManualsViewPath(trimmed)
        : ApiConstants.codesManualsDownloadPath(trimmed);
    final Response<List<int>> response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError(
        preview
            ? 'Unable to preview this file.'
            : 'Unable to download this file.',
      );
    }
    return (
      bytes: Uint8List.fromList(data),
      fileName: _fileNameFromResponse(response, fallback: fallbackName),
    );
  }

  String _fileNameFromResponse(
    Response<List<int>> response, {
    required String fallback,
  }) {
    final Object? raw = response.headers.value('content-disposition');
    if (raw is! String || raw.trim().isEmpty) {
      return fallback;
    }
    final RegExpMatch? utf8Match = RegExp(
      "filename\\*=UTF-8''([^;]+)",
      caseSensitive: false,
    ).firstMatch(raw);
    if (utf8Match != null) {
      final String encoded = utf8Match.group(1)?.trim() ?? '';
      if (encoded.isNotEmpty) {
        try {
          final String decoded = Uri.decodeComponent(encoded);
          if (decoded.isNotEmpty) {
            return decoded;
          }
        } on Object {
          // Fall through.
        }
      }
    }
    final RegExpMatch? plainMatch = RegExp(
      r'filename="?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(raw);
    final String? plain = plainMatch?.group(1)?.trim();
    if (plain != null && plain.isNotEmpty) {
      return plain;
    }
    return fallback;
  }
}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/reports/domain/entities/contract_detail_report.dart';
import 'package:swr_pmis_mobile/src/features/reports/domain/entities/rfi_summary_report.dart';

final rfiSummaryReportRemoteDataSourceProvider =
    Provider<RfiSummaryReportRemoteDataSource>((Ref ref) {
      return RfiSummaryReportRemoteDataSource(ref.watch(dioProvider));
    });

class RfiSummaryReportRemoteDataSource {
  RfiSummaryReportRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<ContractDetailOption>> fetchProjects() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiSummaryProjectsPath,
      queryParameters: <String, dynamic>{
        '_t': DateTime.now().millisecondsSinceEpoch,
      },
    );
    return parseRfiSummaryOptions(response.data);
  }

  Future<List<ContractDetailOption>> fetchContracts(String projectId) async {
    final String id = projectId.trim();
    if (id.isEmpty) {
      return const <ContractDetailOption>[];
    }
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiSummaryContractsPath,
      queryParameters: <String, dynamic>{
        'projectId': id,
        '_t': DateTime.now().millisecondsSinceEpoch,
      },
    );
    return parseRfiSummaryOptions(response.data);
  }

  Future<List<ContractDetailOption>> fetchCategories({
    required String projectId,
    required String contractId,
  }) async {
    final String project = projectId.trim();
    final String contract = contractId.trim();
    if (project.isEmpty || contract.isEmpty) {
      return const <ContractDetailOption>[];
    }
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiSummaryCategoriesPath,
      queryParameters: <String, dynamic>{
        'projectId': project,
        'contractId': contract,
        '_t': DateTime.now().millisecondsSinceEpoch,
      },
    );
    return parseRfiSummaryOptions(response.data);
  }

  Future<RfiSummaryDateRange> fetchDateRange({
    required String projectId,
    required String contractId,
  }) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiSummaryDateRangePath,
      queryParameters: <String, dynamic>{
        'projectId': projectId.trim(),
        'contractId': contractId.trim(),
        '_t': DateTime.now().millisecondsSinceEpoch,
      },
    );
    return RfiSummaryDateRange.fromJson(response.data);
  }

  /// GET Excel bytes. Optional dates use `dateFrom` / `dateTo` as `yyyy-MM-dd`.
  Future<({Uint8List bytes, String fileName})> downloadExcel({
    required String projectId,
    required String contractId,
    required String categoryId,
    String? dateFrom,
    String? dateTo,
  }) async {
    return _downloadReport(
      path: ApiConstants.rfiSummaryReportExcelPath,
      projectId: projectId,
      contractId: contractId,
      categoryId: categoryId,
      dateFrom: dateFrom,
      dateTo: dateTo,
      fallbackFileName: 'rfi_summary_report.xlsx',
    );
  }

  /// GET PDF bytes. Same query parameters as [downloadExcel].
  Future<({Uint8List bytes, String fileName})> downloadPdf({
    required String projectId,
    required String contractId,
    required String categoryId,
    String? dateFrom,
    String? dateTo,
  }) async {
    return _downloadReport(
      path: ApiConstants.rfiSummaryReportPdfPath,
      projectId: projectId,
      contractId: contractId,
      categoryId: categoryId,
      dateFrom: dateFrom,
      dateTo: dateTo,
      fallbackFileName: 'rfi_summary_report.pdf',
    );
  }

  Future<({Uint8List bytes, String fileName})> _downloadReport({
    required String path,
    required String projectId,
    required String contractId,
    required String categoryId,
    String? dateFrom,
    String? dateTo,
    required String fallbackFileName,
  }) async {
    final Response<List<int>> response = await _dio.get<List<int>>(
      path,
      queryParameters: buildRfiSummaryReportQueryParameters(
        projectId: projectId,
        contractId: contractId,
        categoryId: categoryId,
        dateFrom: dateFrom,
        dateTo: dateTo,
        cacheBusterMs: DateTime.now().millisecondsSinceEpoch,
      ),
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(minutes: 3),
      ),
    );
    final List<int>? data = response.data;
    if (response.statusCode != 200 || data == null || data.isEmpty) {
      throw StateError('RFI Summary Report returned an empty file.');
    }
    return (
      bytes: Uint8List.fromList(data),
      fileName: _fileNameFromResponse(
        response,
        fallback: fallbackFileName,
      ),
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

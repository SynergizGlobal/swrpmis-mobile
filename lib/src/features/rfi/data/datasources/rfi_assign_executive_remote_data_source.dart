import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/api_response_reader.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_assign_executive.dart';

final rfiAssignExecutiveRemoteDataSourceProvider =
    Provider<RfiAssignExecutiveRemoteDataSource>((ref) {
      return RfiAssignExecutiveRemoteDataSource(ref.watch(dioProvider));
    });

class RfiAssignExecutiveRemoteDataSource {
  RfiAssignExecutiveRemoteDataSource(this._dio);

  final Dio _dio;

  static final Options _multiQuery = Options(listFormat: ListFormat.multi);

  Future<List<RfiAssignProject>> fetchProjects() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignExecutiveProjectsPath,
    );
    return parseRfiAssignProjects(response.data);
  }

  Future<List<RfiAssignContract>> fetchContracts(
    List<String> projectIds,
  ) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignExecutiveContractsPath,
      queryParameters: <String, dynamic>{'projectIds': projectIds},
      options: _multiQuery,
    );
    return parseRfiAssignContracts(response.data);
  }

  Future<List<String>> fetchStructureTypes(List<String> contractIds) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignExecutiveStructureTypesPath,
      queryParameters: <String, dynamic>{'contractIds': contractIds},
      options: _multiQuery,
    );
    return parseRfiAssignStructureTypes(response.data);
  }

  Future<List<RfiAssignExecutiveOption>> fetchExecutives(
    List<String> contractIds,
  ) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignExecutiveExecutivesPath,
      queryParameters: <String, dynamic>{'contractIds': contractIds},
      options: _multiQuery,
    );
    return parseRfiAssignExecutives(response.data);
  }

  Future<List<RfiAssignStructureOption>> fetchStructures({
    required List<String> contractIds,
    required List<String> structureTypes,
  }) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignExecutiveStructuresPath,
      queryParameters: <String, dynamic>{
        'contractIds': contractIds,
        'structureTypes': structureTypes,
      },
      options: _multiQuery,
    );
    return parseRfiAssignStructures(response.data);
  }

  Future<String> submitAssignExecutive(Map<String, dynamic> body) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.rfiAssignExecutiveSubmitPath,
      data: body,
      options: Options(
        contentType: Headers.jsonContentType,
        responseType: ResponseType.plain,
      ),
    );
    return messageFromResponse(
      response,
      fallback: 'Executives assigned successfully.',
    );
  }

  Future<List<RfiAssignExecutiveLog>> fetchLogs() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.rfiAssignedExecutiveLogsPath,
    );
    return parseRfiAssignExecutiveLogs(response.data);
  }

  Future<void> deleteAssignment(int id) async {
    await _dio.post<dynamic>(ApiConstants.rfiAssignExecutiveDeletePath(id));
  }
}

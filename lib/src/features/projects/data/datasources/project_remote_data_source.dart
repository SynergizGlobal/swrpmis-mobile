import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/api_response_reader.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/projects/domain/project_form.dart';
import 'package:swr_pmis_mobile/src/features/projects/domain/project_list.dart';
import 'package:swr_pmis_mobile/src/features/projects/domain/project_parse.dart';

final projectRemoteDataSourceProvider = Provider<ProjectRemoteDataSource>((
  ref,
) {
  return ProjectRemoteDataSource(ref.watch(dioProvider));
});

class ProjectRemoteDataSource {
  ProjectRemoteDataSource(this._dio);

  final Dio _dio;

  Future<ProjectListSnapshot> fetchList() async {
    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      _get(ApiConstants.projectsListPath),
      _safeGet(ApiConstants.projectTypesPath),
    ]);
    return ProjectListSnapshot(
      rows: parseProjectRows(results[0]),
      projectTypes: results[1] == null
          ? const <ProjectOption>[]
          : parseProjectTypes(results[1]),
    );
  }

  Future<ProjectFormMaster> fetchFormMaster() async {
    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      _get(ApiConstants.projectTypesPath),
      _get(ApiConstants.projectRailwayZonesPath),
      _get(ApiConstants.projectYearListPath),
      _safeGet(ApiConstants.projectDivisionsPath),
      _safeGet(ApiConstants.projectSectionsPath),
      // Web Add Project also loads the full list on open (name/context parity).
      _safeGet(ApiConstants.projectsListPath),
    ]);
    return ProjectFormMaster(
      projectTypes: parseProjectTypes(results[0]),
      railwayZones: parseRailwayZones(results[1]),
      years: parseYearList(results[2]),
      divisions: results[3] == null
          ? const <ProjectOption>[]
          : parseDivisions(results[3]),
      sections: results[4] == null
          ? const <ProjectOption>[]
          : parseSections(results[4]),
    );
  }

  Future<List<ProjectOption>> fetchDivisionsForZone(String railwayZone) async {
    final String zone = railwayZone.trim();
    if (zone.isEmpty) {
      return const <ProjectOption>[];
    }
    Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.projectGetDivisionsPath,
      queryParameters: <String, dynamic>{'railwayZone': zone},
      options: Options(validateStatus: (int? status) => status != null && status < 500),
    );
    if (response.statusCode == 404 || response.statusCode == 405) {
      response = await _dio.post<dynamic>(
        ApiConstants.projectGetDivisionsPath,
        data: <String, dynamic>{'railwayZone': zone},
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          validateStatus: (int? status) => status != null && status < 500,
        ),
      );
    }
    _ensureOk(response);
    return parseDivisions(response.data);
  }

  Future<bool> checkProjectName(String projectName) async {
    final String name = projectName.trim();
    if (name.isEmpty) {
      return false;
    }
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.projectCheckNamePath,
      queryParameters: <String, dynamic>{'project_name': name},
    );
    return parseProjectNameExists(response.data);
  }

  Future<String> addProject(Map<String, dynamic> body) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.projectAddPath,
      data: body,
      options: Options(contentType: Headers.jsonContentType),
    );
    return parseProjectMutationMessage(
      response.data,
      fallback: 'Project added successfully',
    );
  }

  Future<String> updateProject({
    required String projectId,
    required Map<String, dynamic> body,
  }) async {
    final String id = projectId.trim();
    if (id.isEmpty) {
      throw StateError('Missing project id.');
    }
    final Response<dynamic> response = await _dio.put<dynamic>(
      '${ApiConstants.projectUpdatePath}/$id',
      data: body,
      options: Options(contentType: Headers.jsonContentType),
    );
    return parseProjectMutationMessage(
      response.data,
      fallback: 'Project updated successfully',
    );
  }

  Future<String> deleteProject(String projectId) async {
    final String id = projectId.trim();
    if (id.isEmpty) {
      throw StateError('Missing project id.');
    }
    final Response<dynamic> response = await _dio.delete<dynamic>(
      '${ApiConstants.projectDeletePath}/$id',
    );
    return messageFromResponse(
      response,
      fallback: 'Project deleted successfully.',
    );
  }

  Future<String> uploadChainages({
    String? projectId,
    required String filePath,
  }) async {
    final String name = p.basename(filePath);
    final Map<String, dynamic> fields = <String, dynamic>{
      'ProjectChainagesFile': await MultipartFile.fromFile(
        filePath,
        filename: name,
        contentType: DioMediaType.parse(_chainagesMimeType(name)),
      ),
    };
    final String id = projectId?.trim() ?? '';
    if (id.isNotEmpty) {
      fields['project_id_fk'] = id;
    }
    final FormData form = FormData.fromMap(fields);
    try {
      final Response<dynamic> response = await _dio.post<dynamic>(
        ApiConstants.projectUploadChainagesPath,
        data: form,
        options: Options(
          sendTimeout: const Duration(minutes: 5),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      return parseProjectMutationMessage(
        response.data,
        fallback: 'Chainages uploaded successfully',
      );
    } on DioException catch (error) {
      final dynamic body = error.response?.data;
      if (body != null) {
        try {
          return parseProjectMutationMessage(
            body,
            fallback: 'Chainages uploaded successfully',
          );
        } on StateError catch (stateError) {
          throw StateError(stateError.message);
        }
      }
      rethrow;
    }
  }

  static String _chainagesMimeType(String fileName) {
    switch (p.extension(fileName).toLowerCase()) {
      case '.xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case '.xls':
        return 'application/vnd.ms-excel';
      case '.kmz':
        return 'application/vnd.google-earth.kmz';
      case '.kml':
        return 'application/vnd.google-earth.kml+xml';
      case '.csv':
        return 'text/csv';
      default:
        return 'application/octet-stream';
    }
  }

  Future<dynamic> _get(String path) async {
    final Response<dynamic> response = await _dio.get<dynamic>(path);
    return response.data;
  }

  Future<dynamic> _safeGet(String path) async {
    try {
      return await _get(path);
    } on Object {
      return null;
    }
  }

  void _ensureOk(Response<dynamic> response) {
    final int? status = response.statusCode;
    if (status != null && status >= 400) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        message: 'Request failed ($status)',
      );
    }
  }
}

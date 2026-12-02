import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/features/projects/data/datasources/project_remote_data_source.dart';

class _DeleteEmptyBodyAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.method, 'DELETE');
    expect(
      options.path,
      '${ApiConstants.projectDeletePath}/P05',
    );
    return ResponseBody.fromString('', 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }
}

void main() {
  test('deleteProject succeeds with empty 200 body', () async {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        responseType: ResponseType.json,
      ),
    );
    dio.httpClientAdapter = _DeleteEmptyBodyAdapter();
    final ProjectRemoteDataSource source = ProjectRemoteDataSource(dio);

    final String message = await source.deleteProject('P05');
    expect(message, 'Project deleted successfully.');
  });
}
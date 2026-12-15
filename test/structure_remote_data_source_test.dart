import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/tolerant_api_transformer.dart';
import 'package:swr_pmis_mobile/src/features/structures/data/datasources/structure_remote_data_source.dart';

class _SavePlainTextAdapter implements HttpClientAdapter {
  _SavePlainTextAdapter({
    required this.body,
    this.expectPlainResponseType = true,
  });

  final String body;
  final bool expectPlainResponseType;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    expect(options.method, 'POST');
    expect(options.path, ApiConstants.structuresSaveOrUpdatePath);
    if (expectPlainResponseType) {
      expect(options.responseType, ResponseType.plain);
    }
    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: ['text/plain; charset=utf-8'],
    });
  }
}

void main() {
  test('saveOrUpdate returns plain-text success message on 200', () async {
    const String serverMessage = 'Structure types saved for project.';
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        responseType: ResponseType.json,
      ),
    );
    dio.httpClientAdapter = _SavePlainTextAdapter(body: serverMessage);
    final StructureRemoteDataSource source = StructureRemoteDataSource(dio);

    final String message = await source.saveOrUpdate(<String, dynamic>{
      'project': 'P01',
      'structureTypes': <dynamic>[],
    });
    expect(message, serverMessage);
  });

  test('saveOrUpdate falls back when 200 body is empty', () async {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        responseType: ResponseType.json,
      ),
    );
    dio.httpClientAdapter = _SavePlainTextAdapter(body: '');
    final StructureRemoteDataSource source = StructureRemoteDataSource(dio);

    final String message = await source.saveOrUpdate(<String, dynamic>{
      'project': 'P01',
      'structureTypes': <dynamic>[],
    });
    expect(message, 'Structure saved successfully.');
  });

  test('saveOrUpdate parses JSON success body', () async {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        responseType: ResponseType.json,
      ),
    );
    dio.httpClientAdapter = _SavePlainTextAdapter(
      body: jsonEncode(<String, String>{'message': 'Updated structure data.'}),
    );
    final StructureRemoteDataSource source = StructureRemoteDataSource(dio);

    final String message = await source.saveOrUpdate(<String, dynamic>{
      'project': 'P01',
      'structureTypes': <dynamic>[],
    });
    expect(message, 'Updated structure data.');
  });

  test('saveOrUpdate works with global tolerant transformer and json type', () async {
    const String serverMessage = 'Structure types saved for project.';
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: 'https://example.test',
        responseType: ResponseType.json,
      ),
    );
    dio.transformer = TolerantApiTransformer();
    dio.httpClientAdapter = _SavePlainTextAdapter(
      body: serverMessage,
      expectPlainResponseType: false,
    );
    final StructureRemoteDataSource source = StructureRemoteDataSource(dio);

    final String message = await source.saveOrUpdate(<String, dynamic>{
      'project': 'P01',
      'structureTypes': <dynamic>[],
    });
    expect(message, serverMessage);
  });
}
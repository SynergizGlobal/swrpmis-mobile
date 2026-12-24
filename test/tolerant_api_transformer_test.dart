import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/network/tolerant_api_transformer.dart';

void main() {
  group('tolerantDecodeUtf8Bytes', () {
    test('empty body is null', () {
      expect(tolerantDecodeUtf8Bytes(Uint8List(0)), isNull);
    });

    test('whitespace-only body is null', () {
      expect(tolerantDecodeUtf8Bytes(utf8.encode('  \n  ')), isNull);
    });

    test('plain text success message', () {
      expect(
        tolerantDecodeUtf8Bytes(utf8.encode('Saved successfully.')),
        'Saved successfully.',
      );
    });

    test('JSON object string decodes to map', () {
      final dynamic value = tolerantDecodeUtf8Bytes(
        utf8.encode('{"message":"Done"}'),
      );
      expect(value, isA<Map>());
      expect(value['message'], 'Done');
    });

    test('JSON array decodes to list', () {
      final dynamic value = tolerantDecodeUtf8Bytes(utf8.encode('[1,2]'));
      expect(value, [1, 2]);
    });
  });

  group('TolerantApiTransformer', () {
    final TolerantApiTransformer transformer = TolerantApiTransformer();

    test('skips bytes response type', () async {
      final Uint8List payload = Uint8List.fromList(<int>[1, 2, 3]);
      final dynamic result = await transformer.transformResponse(
        RequestOptions(responseType: ResponseType.bytes),
        ResponseBody.fromBytes(payload, 200),
      );
      expect(result, payload);
    });

    test('skips stream response type', () async {
      final ResponseBody body = ResponseBody.fromString('x', 200);
      final dynamic result = await transformer.transformResponse(
        RequestOptions(responseType: ResponseType.stream),
        body,
      );
      expect(result, same(body));
    });

    test('json response type tolerates plain text body', () async {
      const String message = 'Structure types saved for project.';
      final dynamic result = await transformer.transformResponse(
        RequestOptions(responseType: ResponseType.json),
        ResponseBody.fromString(
          message,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      expect(result, message);
    });

    test('json response type decodes JSON map', () async {
      final dynamic result = await transformer.transformResponse(
        RequestOptions(responseType: ResponseType.json),
        ResponseBody.fromString(
          '{"items":[]}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
      expect(result, isA<Map>());
      expect(result['items'], isEmpty);
    });

    test('already-decoded map is not used by transformer (decode helper only)', () {
      // Document contract: transform works on bytes; callers normalize via
      // api_response_reader when they receive dynamic data from Dio.
      final Map<String, dynamic> map = <String, dynamic>{'a': 1};
      expect(tolerantDecodeUtf8Bytes(utf8.encode(jsonEncode(map))), map);
    });
  });
}
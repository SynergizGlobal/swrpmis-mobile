import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/network/api_response_reader.dart';

Response<dynamic> _response({
  required int status,
  dynamic data,
}) {
  return Response<dynamic>(
    data: data,
    statusCode: status,
    requestOptions: RequestOptions(path: '/test'),
  );
}

void main() {
  group('readApiResponse', () {
    test('null body on 200 is ok', () {
      final ApiResult result = readApiResponse(_response(status: 200, data: null));
      expect(result.ok, isTrue);
      expect(result.message, isNull);
    });

    test('empty and whitespace bodies on 200 are ok', () {
      expect(readApiResponse(_response(status: 200, data: '')).ok, isTrue);
      expect(readApiResponse(_response(status: 200, data: '   ')).ok, isTrue);
    });

    test('plain text body', () {
      final ApiResult result = readApiResponse(
        _response(status: 200, data: 'Deleted ok'),
      );
      expect(result.ok, isTrue);
      expect(result.message, 'Deleted ok');
      expect(result.data, 'Deleted ok');
    });

    test('JSON map with message', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: <String, dynamic>{'message': 'Saved'},
      ));
      expect(result.ok, isTrue);
      expect(result.message, 'Saved');
    });

    test('JSON map with success true', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: <String, dynamic>{'success': true, 'message': 'Done'},
      ));
      expect(result.ok, isTrue);
      expect(result.message, 'Done');
    });

    test('JSON map with success as message string', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: <String, dynamic>{
          'success': 'Chainages uploaded successfully',
        },
      ));
      expect(result.ok, isTrue);
      expect(result.message, 'Chainages uploaded successfully');
    });

    test('JSON map with success false fails while 200', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: <String, dynamic>{'success': false, 'message': 'Not allowed'},
      ));
      expect(result.ok, isFalse);
      expect(result.message, 'Not allowed');
    });

    test('JSON list body', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: <dynamic>[1, 2],
      ));
      expect(result.ok, isTrue);
      expect(result.data, isList);
    });

    test('JSON-in-string body', () {
      final ApiResult result = readApiResponse(_response(
        status: 200,
        data: '{"message":"From string"}',
      ));
      expect(result.ok, isTrue);
      expect(result.message, 'From string');
    });

    test('non-2xx is not ok', () {
      final ApiResult result = readApiResponse(_response(
        status: 400,
        data: <String, dynamic>{'message': 'Bad input'},
      ));
      expect(result.ok, isFalse);
      expect(result.message, 'Bad input');
    });
  });

  group('messageFromResponse', () {
    test('uses fallback when body empty on 200', () {
      expect(
        messageFromResponse(
          _response(status: 200, data: null),
          fallback: 'Project deleted successfully.',
        ),
        'Project deleted successfully.',
      );
    });

    test('throws when success is false', () {
      expect(
        () => messageFromResponse(
          _response(
            status: 200,
            data: <String, dynamic>{'success': false, 'message': 'Denied'},
          ),
          fallback: 'Fallback',
        ),
        throwsStateError,
      );
    });
  });

  group('messageFromDioErrorBody', () {
    test('plain text error body', () {
      final DioException error = DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response<dynamic>(
          data: 'Project not found',
          statusCode: 404,
          requestOptions: RequestOptions(path: '/x'),
        ),
        type: DioExceptionType.badResponse,
      );
      expect(messageFromDioErrorBody(error), 'Project not found');
    });
  });
}
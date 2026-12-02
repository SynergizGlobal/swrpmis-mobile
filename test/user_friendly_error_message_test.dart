import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';

void main() {
  test('badResponse with plain text body', () {
    final DioException error = DioException(
      requestOptions: RequestOptions(path: '/projects/delete/P05'),
      response: Response<dynamic>(
        data: 'Cannot delete active project',
        statusCode: 400,
        requestOptions: RequestOptions(path: '/projects/delete/P05'),
      ),
      type: DioExceptionType.badResponse,
    );
    expect(
      userFriendlyErrorMessage(error),
      'Cannot delete active project',
    );
  });

  test('unknown DioException with FormatException cause', () {
    final DioException error = DioException(
      requestOptions: RequestOptions(path: '/logs'),
      type: DioExceptionType.unknown,
      error: const FormatException('Unexpected character'),
    );
    expect(
      userFriendlyErrorMessage(error),
      'Server returned an unexpected response format.',
    );
  });
}

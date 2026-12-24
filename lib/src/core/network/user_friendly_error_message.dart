import 'package:dio/dio.dart';
import 'package:swr_pmis_mobile/src/core/network/activity_register_api_path.dart';
import 'package:swr_pmis_mobile/src/core/network/api_response_reader.dart';

/// Activity Register dialogs keep the backend `message`, including on 500.
/// 401 still uses the session-expired copy.
String activityRegisterDialogMessage(Object error) {
  if (error is! DioException) {
    return error.toString();
  }
  final int? code = error.response?.statusCode;
  if (code != 401) {
    final String? fromBody = messageFromDioErrorBody(error);
    if (fromBody != null && fromBody.isNotEmpty) {
      return fromBody;
    }
  }
  return userFriendlyErrorMessage(error);
}

String userFriendlyErrorMessage(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Request timed out. Please try again.';
    case DioExceptionType.connectionError:
      return 'No internet connection. Please check your network.';
    case DioExceptionType.badResponse:
      final int? code = error.response?.statusCode;
      if (code == 401) {
        return 'Session expired. Please sign in again.';
      }
      if (code == 403) {
        // Activity Register: keep backend message; other modules keep logout copy.
        if (isActivityRegisterApiPath(error.requestOptions.path)) {
          final String? fromBody = messageFromDioErrorBody(error);
          if (fromBody != null && fromBody.isNotEmpty) {
            return fromBody;
          }
          final dynamic data = error.response?.data;
          if (data is Map && data['message'] != null) {
            final String text = data['message'].toString().trim();
            if (text.isNotEmpty) {
              return text;
            }
          }
        }
        return 'Session expired. Please sign in again.';
      }
      if (code != null && code >= 500) {
        return 'Server error. Please try again later.';
      }
      final String? fromBody = messageFromDioErrorBody(error);
      if (fromBody != null && fromBody.isNotEmpty) {
        return fromBody;
      }
      final dynamic data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return 'Something went wrong (${code ?? 'error'}).';
    case DioExceptionType.cancel:
      return 'Request cancelled.';
    case DioExceptionType.badCertificate:
      return 'Secure connection failed.';
    case DioExceptionType.unknown:
      final Object? cause = error.error;
      if (cause is FormatException) {
        return 'Server returned an unexpected response format.';
      }
      return error.message?.isNotEmpty == true
          ? error.message!
          : 'Unexpected network error.';
    case DioExceptionType.transformTimeout:
      return 'Request timed out while processing the response.';
  }
}

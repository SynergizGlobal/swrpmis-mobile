import 'dart:convert';

import 'package:dio/dio.dart';

/// Normalized outcome for any Dio [Response] (JSON, plain text, or empty).
class ApiResult {
  const ApiResult({
    required this.ok,
    this.statusCode,
    this.message,
    this.data,
  });

  final bool ok;
  final int? statusCode;

  /// User-facing text extracted from the body, if any.
  final String? message;

  /// Body after light normalization (decoded JSON when applicable).
  final dynamic data;
}

bool isHttpSuccess(int? statusCode) {
  return statusCode != null && statusCode >= 200 && statusCode < 300;
}

/// Never throws on body shape. HTTP 2xx is success unless the body has
/// `success: false` as a [bool] (string success messages are not failures).
ApiResult readApiResponse(Response<dynamic> response) {
  final int? statusCode = response.statusCode;
  final dynamic normalized = normalizeApiBody(response.data);
  final bool explicitFailure = _hasExplicitSuccessFalse(normalized);
  final bool ok = isHttpSuccess(statusCode) && !explicitFailure;
  return ApiResult(
    ok: ok,
    statusCode: statusCode,
    message: _extractMessage(normalized),
    data: normalized,
  );
}

/// Success message for a completed [Response], or [fallback] when the body is
/// empty. Throws [StateError] when [readApiResponse] reports failure.
String messageFromResponse(
  Response<dynamic> response, {
  required String fallback,
}) {
  final ApiResult result = readApiResponse(response);
  if (!result.ok) {
    throw StateError(
      _pickMessage(result.message, fallback: 'Request failed.'),
    );
  }
  return _pickMessage(result.message, fallback: fallback);
}

String messageFromBody(dynamic body, {String? fallback}) {
  final String? extracted = _extractMessage(normalizeApiBody(body));
  if (extracted != null && extracted.isNotEmpty) {
    if (extracted.toLowerCase() == 'true') {
      return fallback ?? '';
    }
    return extracted;
  }
  return fallback ?? '';
}

/// Coerces null, whitespace, plain text, JSON maps/lists, and JSON strings.
dynamic normalizeApiBody(dynamic raw) {
  if (raw == null) {
    return null;
  }
  if (raw is String) {
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } on Object {
      return trimmed;
    }
  }
  return raw;
}

bool _hasExplicitSuccessFalse(dynamic normalized) {
  if (normalized is! Map) {
    return false;
  }
  final Object? success =
      normalized['success'] ?? normalized['Success'];
  return success is bool && !success;
}

String? _extractMessage(dynamic normalized) {
  if (normalized == null) {
    return null;
  }
  if (normalized is String) {
    final String text = normalized.trim();
    return text.isEmpty ? null : text;
  }
  if (normalized is Map) {
    return _messageFromMap(Map<String, dynamic>.from(normalized));
  }
  return null;
}

String? _messageFromMap(Map<String, dynamic> map) {
  for (final String key in const <String>[
    'message',
    'msg',
    'result',
    'error',
    'Error',
  ]) {
    final String? text = _asNonEmptyString(map[key]);
    if (text != null) {
      return text;
    }
  }
  final Object? success = map['success'] ?? map['Success'];
  if (success is String) {
    final String text = success.trim();
    if (text.isNotEmpty && text.toLowerCase() != 'true' && text.toLowerCase() != 'false') {
      return text;
    }
  }
  return null;
}

String? _asNonEmptyString(dynamic value) {
  if (value == null) {
    return null;
  }
  final String text = value.toString().trim();
  return text.isEmpty ? null : text;
}

String _pickMessage(String? message, {required String fallback}) {
  if (message != null && message.isNotEmpty) {
    return message;
  }
  return fallback;
}

/// Best-effort message from a [DioException] response body (JSON or plain text).
String? messageFromDioErrorBody(DioException error) {
  final dynamic data = error.response?.data;
  if (data == null) {
    return null;
  }
  final String? fromBody = _extractMessage(normalizeApiBody(data));
  if (fromBody == null || fromBody.isEmpty) {
    return null;
  }
  return _capUserMessage(fromBody);
}

String _capUserMessage(String text) {
  final String trimmed = text.trim();
  if (trimmed.isEmpty) {
    return trimmed;
  }
  const int maxLen = 400;
  if (trimmed.length <= maxLen) {
    return trimmed;
  }
  return '${trimmed.substring(0, maxLen)}…';
}
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Decodes UTF-8 response bytes for [ResponseType.json] without throwing when
/// the body is plain text or empty (PMIS write APIs often return HTTP 200 with
/// non-JSON bodies while still using JSON response typing).
dynamic tolerantDecodeUtf8Bytes(Uint8List bytes) {
  if (bytes.isEmpty) {
    return null;
  }
  final String text = utf8.decode(bytes, allowMalformed: true);
  final String trimmed = text.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  try {
    return jsonDecode(trimmed);
  } on FormatException {
    return trimmed;
  }
}

/// Dio [Transformer] that keeps valid JSON as [Map]/[List], but leaves plain
/// text and empty bodies as [String] or `null` instead of raising
/// [FormatException]. Skips [ResponseType.bytes] and [ResponseType.stream].
class TolerantApiTransformer extends Transformer {
  TolerantApiTransformer({Transformer? requestDelegate})
      : _requestDelegate = requestDelegate ?? FusedTransformer.sync();

  final Transformer _requestDelegate;

  @override
  Future<String> transformRequest(RequestOptions options) {
    return _requestDelegate.transformRequest(options);
  }

  @override
  Future<dynamic> transformResponse(
    RequestOptions options,
    ResponseBody responseBody,
  ) async {
    final ResponseType responseType = options.responseType;
    if (responseType == ResponseType.stream) {
      return responseBody;
    }

    final Uint8List bytes = await _consolidateBytes(responseBody.stream);

    if (responseType == ResponseType.bytes) {
      return bytes;
    }

    if (responseType == ResponseType.json) {
      return tolerantDecodeUtf8Bytes(bytes);
    }

    return utf8.decode(bytes, allowMalformed: true);
  }
}

Future<Uint8List> _consolidateBytes(Stream<List<int>> stream) async {
  final BytesBuilder builder = BytesBuilder(copy: false);
  await stream.forEach(builder.add);
  return builder.takeBytes();
}
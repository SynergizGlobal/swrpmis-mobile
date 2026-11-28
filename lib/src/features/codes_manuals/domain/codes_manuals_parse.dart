import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';

CodesManualsSnapshot parseCodesManualsList(dynamic data) {
  final Map<String, dynamic>? root = _asMap(data);
  if (root == null) {
    return CodesManualsSnapshot.empty;
  }
  final Map<String, dynamic> payload = _asMap(root['data']) ?? root;
  final List<CodesManualsItem> items = <CodesManualsItem>[];
  for (final Map<String, dynamic> json in _maps(payload['items'])) {
    final CodesManualsItem? item = _item(json);
    if (item != null) {
      items.add(item);
    }
  }
  return CodesManualsSnapshot(
    items: items,
    total: _int(payload['totalElements'] ?? payload['total']) ?? items.length,
    page: _int(payload['page']) ?? 1,
    size: _int(payload['size']) ?? (items.isEmpty ? 10 : items.length),
    totalPages: _int(payload['totalPages']) ?? 0,
  );
}

CodesManualsUploadResult parseCodesManualsUpload(dynamic data) {
  final Map<String, dynamic>? root = _asMap(data);
  if (root == null) {
    throw StateError('Upload failed.');
  }
  final bool success = root['success'] == true;
  final String message = _display(
    root['message'] ?? (success ? 'Uploaded successfully.' : 'Upload failed.'),
  );
  if (!success) {
    throw StateError(message.isEmpty ? 'Upload failed.' : message);
  }
  final Map<String, dynamic>? payload = _asMap(root['data']);
  final String id = _display(payload?['id'] ?? root['id']);
  return CodesManualsUploadResult(
    id: id,
    message: message.isEmpty ? 'Uploaded successfully.' : message,
  );
}

String? codesManualsApiMessage(dynamic data) {
  final Map<String, dynamic>? root = _asMap(data);
  if (root == null) {
    return null;
  }
  final String message = _display(root['message']);
  return message.isEmpty ? null : message;
}

CodesManualsItem? _item(Map<String, dynamic> json) {
  final String id = _display(json['id']);
  final String title = _display(json['title'] ?? json['description']);
  if (id.isEmpty && title.isEmpty) {
    return null;
  }
  return CodesManualsItem(
    id: id.isEmpty ? title : id,
    title: title.isEmpty ? id : title,
    referenceNumber: _display(
      json['referenceNumber'] ?? json['reference_number'] ?? json['refNumber'],
    ),
    discipline: _display(json['discipline']),
    documentType: _display(
      json['documentType'] ?? json['document_type'] ?? json['type'],
    ),
    fileName: _display(json['fileName'] ?? json['file_name'] ?? json['name']),
  );
}

Iterable<Map<String, dynamic>> _maps(dynamic data) sync* {
  if (data is! List) {
    return;
  }
  for (final dynamic item in data) {
    final Map<String, dynamic>? map = _asMap(item);
    if (map != null) {
      yield map;
    }
  }
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return null;
}

String _display(dynamic value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

int? _int(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString().trim());
}

import 'package:intl/intl.dart';

/// Parsed `GET /api/validation/get-details?validationId=` payload.
class RfiValidationDetails {
  const RfiValidationDetails({
    required this.rfiNumber,
    required this.rfiCategory,
    required this.projectName,
    required this.contractName,
    required this.rfiReOpened,
    required this.reopenReason,
    required this.siteImages,
    required this.files,
    this.rfiId,
    this.validationId,
  });

  final String rfiNumber;
  final String rfiCategory;
  final String projectName;
  final String contractName;
  final bool rfiReOpened;
  final String reopenReason;
  final List<RfiValidationSiteImage> siteImages;
  final List<RfiValidationSupportFile> files;

  /// Numeric / long RFI id when the details payload includes it.
  final String? rfiId;

  /// Validation record id when the details payload includes it.
  final String? validationId;

  factory RfiValidationDetails.fromResponse(dynamic data) {
    final Map<String, dynamic> root = unwrapRfiValidationDetailsMap(data);
    final Map<String, dynamic> nested = _asMap(
      root['rfi'] ?? root['rfiDetails'] ?? root['details'],
    );
    final Map<String, dynamic> src = nested.isEmpty
        ? root
        : <String, dynamic>{...nested, ...root};

    return RfiValidationDetails(
      rfiNumber: _displayRfiNumber(src),
      rfiCategory: _firstText(src, const <String>['rfiCategory', 'category']),
      projectName: _firstText(src, const <String>['projectName', 'project']),
      contractName: _firstText(src, const <String>['contractName', 'contract']),
      rfiReOpened: _bool(
        src['rfiReOpened'] ??
            src['isRfiReOpened'] ??
            src['isRfiReopened'] ??
            src['rfiReopened'],
      ),
      reopenReason: _firstText(src, const <String>[
        'reopenReason',
        'reOpenReason',
        'rfiReopenReason',
      ]),
      siteImages: parseRfiValidationSiteImages(
        src['siteImages'] ?? src['siteImgs'] ?? src['images'],
      ),
      files: parseRfiValidationSupportFiles(
        src['files'] ?? src['supportFiles'] ?? src['attachments'],
      ),
      rfiId: _optionalText(
        src['longRfiId'] ?? src['rfi_id'] ?? _numericRfiId(src['rfiId']),
      ),
      validationId: _optionalText(
        src['validationId'] ?? src['longRfiValidateId'] ?? src['rfiValidateId'],
      ),
    );
  }
}

class RfiValidationSiteImage {
  const RfiValidationSiteImage({
    required this.id,
    required this.fileName,
    this.originalFileName = '',
    this.uploadedBy = '',
    this.uploadedAt = '',
  });

  final String id;

  /// Human name shown in the UI (`originalFileName`, never the stored UUID).
  final String fileName;
  final String originalFileName;
  final String uploadedBy;

  /// Local display time, e.g. `22-12-2026 05:25 PM`.
  final String uploadedAt;
}

class RfiValidationSupportFile {
  const RfiValidationSupportFile({
    required this.id,
    required this.fileName,
    required this.description,
    this.originalFileName = '',
    this.uploadedBy = '',
    this.uploadedAt = '',
  });

  final String id;

  /// Human name shown in the UI (`originalFileName`, never the stored UUID).
  final String fileName;
  final String description;
  final String originalFileName;
  final String uploadedBy;

  /// Local display time, e.g. `22-12-2026 05:25 PM`.
  final String uploadedAt;
}

/// Unwraps common envelopes: a bare object, `{data: {...}}`, or
/// `{data: {data: {...}}}` (web reads `res.data.data`).
Map<String, dynamic> unwrapRfiValidationDetailsMap(dynamic data) {
  Object? current = data;
  for (int i = 0; i < 4; i++) {
    if (current is! Map) {
      return const <String, dynamic>{};
    }
    final Map<String, dynamic> map = Map<String, dynamic>.from(current);
    final Object? nested = map['data'];
    if (nested is Map && !_looksLikeDetails(map)) {
      current = nested;
      continue;
    }
    if (nested is Map && _looksLikeDetails(Map<String, dynamic>.from(nested))) {
      return Map<String, dynamic>.from(nested);
    }
    return map;
  }
  return current is Map
      ? Map<String, dynamic>.from(current)
      : const <String, dynamic>{};
}

List<RfiValidationSiteImage> parseRfiValidationSiteImages(Object? value) {
  return _itemMaps(value)
      .map((Map<String, dynamic> map) {
        final String id = _firstText(map, const <String>[
          'id',
          'imageId',
          'siteImageId',
          'fileId',
        ]);
        final String originalFileName = _firstText(map, const <String>[
          'originalFileName',
          'original_file_name',
        ]);
        final String storedName = _firstText(map, const <String>[
          'imageFileName',
          'fileName',
          'name',
          'imageName',
          'file',
        ]);
        final String fileName = originalFileName.isNotEmpty
            ? originalFileName
            : storedName;
        if (id.isEmpty && fileName.isEmpty) {
          return null;
        }
        return RfiValidationSiteImage(
          id: id,
          fileName: fileName,
          originalFileName: originalFileName,
          uploadedBy: _firstText(map, const <String>[
            'uploadedBy',
            'uploaded_by',
          ]),
          uploadedAt: formatRfiValidationUploadedAt(map['uploadedAt']),
        );
      })
      .whereType<RfiValidationSiteImage>()
      .toList(growable: false);
}

List<RfiValidationSupportFile> parseRfiValidationSupportFiles(Object? value) {
  return _itemMaps(value)
      .map((Map<String, dynamic> map) {
        final String id = _firstText(map, const <String>[
          'id',
          'fileId',
          'attachmentId',
        ]);
        final String originalFileName = _firstText(map, const <String>[
          'originalFileName',
          'original_file_name',
        ]);
        final String storedName = _firstText(map, const <String>[
          'fileName',
          'name',
          'file',
        ]);
        final String fileName = originalFileName.isNotEmpty
            ? originalFileName
            : storedName;
        if (id.isEmpty && fileName.isEmpty) {
          return null;
        }
        return RfiValidationSupportFile(
          id: id,
          fileName: fileName,
          originalFileName: originalFileName,
          description: _firstText(map, const <String>[
            'description',
            'desc',
            'fileDescription',
          ]),
          uploadedBy: _firstText(map, const <String>[
            'uploadedBy',
            'uploaded_by',
          ]),
          uploadedAt: formatRfiValidationUploadedAt(map['uploadedAt']),
        );
      })
      .whereType<RfiValidationSupportFile>()
      .toList(growable: false);
}

/// Web `uploadedAt` is a Java array `[y, m, d, h, min, s, nano]`.
String formatRfiValidationUploadedAt(Object? value) {
  final DateTime? parsed = _parseUploadedAt(value);
  if (parsed == null) {
    return '';
  }
  return DateFormat('dd-MM-yyyy hh:mm a').format(parsed);
}

String rfiValidationUploadMeta({
  required String uploadedBy,
  required String uploadedAt,
}) {
  if (uploadedBy.isNotEmpty && uploadedAt.isNotEmpty) {
    return '$uploadedBy · $uploadedAt';
  }
  if (uploadedBy.isNotEmpty) {
    return uploadedBy;
  }
  return uploadedAt;
}

DateTime? _parseUploadedAt(Object? value) {
  if (value is List && value.length >= 5) {
    final int? year = _intAt(value, 0);
    final int? month = _intAt(value, 1);
    final int? day = _intAt(value, 2);
    final int? hour = _intAt(value, 3);
    final int? minute = _intAt(value, 4);
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null) {
      return null;
    }
    final int second = value.length > 5 ? (_intAt(value, 5) ?? 0) : 0;
    final int nano = value.length > 6 ? (_intAt(value, 6) ?? 0) : 0;
    return DateTime(year, month, day, hour, minute, second, 0, nano ~/ 1000);
  }
  if (value is String) {
    final String text = value.trim();
    if (text.isEmpty) {
      return null;
    }
    return DateTime.tryParse(text)?.toLocal();
  }
  return null;
}

int? _intAt(List<dynamic> values, int index) {
  final Object? value = values[index];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

bool _looksLikeDetails(Map<String, dynamic> map) {
  for (final String key in const <String>[
    'rfiNumber',
    'rfiCategory',
    'projectName',
    'contractName',
    'siteImages',
    'files',
    'rfiReOpened',
    'reopenReason',
  ]) {
    if (map.containsKey(key)) {
      return true;
    }
  }
  return false;
}

List<Map<String, dynamic>> _itemMaps(Object? value) {
  if (value is! List) {
    return const <Map<String, dynamic>>[];
  }
  final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
  for (final Object? item in value) {
    if (item is Map) {
      out.add(Map<String, dynamic>.from(item));
    } else {
      final String text = _text(item);
      if (text.isNotEmpty) {
        out.add(<String, dynamic>{'fileName': text, 'id': text});
      }
    }
  }
  return out;
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return const <String, dynamic>{};
}

String _firstText(Map<String, dynamic> map, List<String> keys) {
  for (final String key in keys) {
    final String text = _text(map[key]);
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '';
}

String? _optionalText(Object? value) {
  final String text = _text(value);
  return text.isEmpty ? null : text;
}

String _displayRfiNumber(Map<String, dynamic> src) {
  final String named = _firstText(src, const <String>[
    'rfiNumber',
    'rfiNo',
    'stringRfiId',
  ]);
  if (named.isNotEmpty) {
    return named;
  }
  final String rfiId = _text(src['rfiId']);
  if (rfiId.isNotEmpty && int.tryParse(rfiId) == null) {
    return rfiId;
  }
  return '';
}

/// Prefer a numeric rfiId; skip display numbers like `RFI_W_...`.
Object? _numericRfiId(Object? value) {
  if (value is num) {
    return value;
  }
  if (value is String) {
    final String text = value.trim();
    if (int.tryParse(text) != null) {
      return text;
    }
  }
  return null;
}

String _text(Object? value) {
  if (value == null) {
    return '';
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  return text;
}

bool _bool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final String text = value.trim().toLowerCase();
    return text == 'true' || text == '1' || text == 'yes';
  }
  return false;
}

class CodesManualsItem {
  const CodesManualsItem({
    required this.id,
    required this.title,
    required this.referenceNumber,
    required this.discipline,
    required this.documentType,
    required this.fileName,
  });

  final String id;
  final String title;
  final String referenceNumber;
  final String discipline;
  final String documentType;
  final String fileName;
}

class CodesManualsQuery {
  const CodesManualsQuery({
    this.search = '',
    this.type = '',
    this.discipline = '',
    this.sort = titleAsc,
    this.page = 1,
    this.pageSize = 10,
  });

  static const String titleAsc = 'title_asc';
  static const String titleDesc = 'title_desc';

  static const List<String> documentTypes = <String>[
    'RDSO Specification',
    'IS Code',
    'BIS Code',
    'Method Statement',
    'User Manual',
    'Standard Drawing',
    'Technical Specification',
    'Technical Guidelines',
    'Railway Board Circular',
    'Other',
  ];

  static const List<String> disciplines = <String>[
    'Civil',
    'Track',
    'Electrical',
    'OHE',
    'Signalling',
    'Telecom',
  ];

  final String search;
  final String type;
  final String discipline;
  final String sort;
  final int page;
  final int pageSize;

  Map<String, dynamic> queryParameters() {
    final Map<String, dynamic> params = <String, dynamic>{
      'page': page < 1 ? 1 : page,
      'size': pageSize < 1 ? 10 : pageSize,
      'sort': sort.trim().isEmpty ? titleAsc : sort.trim(),
    };
    final String searchValue = search.trim();
    if (searchValue.isNotEmpty) {
      params['search'] = searchValue;
    }
    final String typeValue = type.trim();
    if (typeValue.isNotEmpty) {
      params['type'] = typeValue;
    }
    final String disciplineValue = discipline.trim();
    if (disciplineValue.isNotEmpty) {
      params['discipline'] = disciplineValue;
    }
    return params;
  }

  CodesManualsQuery copyWith({
    String? search,
    String? type,
    String? discipline,
    String? sort,
    int? page,
    int? pageSize,
  }) {
    return CodesManualsQuery(
      search: search ?? this.search,
      type: type ?? this.type,
      discipline: discipline ?? this.discipline,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }
}

class CodesManualsSnapshot {
  const CodesManualsSnapshot({
    this.items = const <CodesManualsItem>[],
    this.total = 0,
    this.page = 1,
    this.size = 10,
    this.totalPages = 0,
  });

  static const CodesManualsSnapshot empty = CodesManualsSnapshot();

  final List<CodesManualsItem> items;
  final int total;
  final int page;
  final int size;
  final int totalPages;
}

class CodesManualsUploadRequest {
  const CodesManualsUploadRequest({
    required this.title,
    required this.referenceNumber,
    required this.discipline,
    required this.documentType,
    required this.filePath,
    required this.fileName,
  });

  final String title;
  final String referenceNumber;
  final String discipline;
  final String documentType;
  final String filePath;
  final String fileName;
}

class CodesManualsUploadResult {
  const CodesManualsUploadResult({
    required this.id,
    required this.message,
  });

  final String id;
  final String message;
}

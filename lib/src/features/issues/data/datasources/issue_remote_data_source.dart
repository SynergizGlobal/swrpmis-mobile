import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_hosts.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_form.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_list.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_parse.dart';

final issueRemoteDataSourceProvider = Provider<IssueRemoteDataSource>((ref) {
  return IssueRemoteDataSource(ref.watch(dioProvider));
});

class IssueAttachmentUploadItem {
  const IssueAttachmentUploadItem({
    required this.issueFileType,
    this.issueFileId = '',
    required this.fileName,
    this.localPath = '',
  });

  final String issueFileType;
  final String issueFileId;
  final String fileName;
  final String localPath;

  Map<String, String> toMetadataJson() {
    return <String, String>{
      'issue_file_type': issueFileType,
      'issue_file_id': localPath.trim().isNotEmpty ? '' : issueFileId,
      'file_name': fileName,
    };
  }
}

class IssueRemoteDataSource {
  IssueRemoteDataSource(this._dio);

  final Dio _dio;

  Future<IssueListSnapshot> fetch(
    IssueListQuery query, {
    IssueFilterField? changed,
    IssueListSnapshot previous = IssueListSnapshot.empty,
  }) async {
    final List<IssueListCall> calls = issueListCalls(changed: changed);
    final Map<String, String> body = query.toJson();
    List<IssueOption> contracts = previous.contracts;
    List<IssueOption> otherOrganizations = previous.otherOrganizations;
    List<IssueOption> hods = previous.hods;
    List<IssueOption> departments = previous.departments;
    List<IssueOption> categories = previous.categories;
    List<IssueOption> statuses = previous.statuses;
    List<IssueRow> issues = previous.issues;
    final List<Future<void>> jobs = <Future<void>>[];

    void addOptions(
      IssueListCall call,
      String path,
      List<IssueOption> Function(dynamic data) parse,
      void Function(List<IssueOption> value) assign,
    ) {
      if (!calls.contains(call)) {
        return;
      }
      jobs.add(
        _post(path, body).then((dynamic data) {
          assign(parse(data));
        }),
      );
    }

    addOptions(
      IssueListCall.contracts,
      ApiConstants.issueContractsFilterPath,
      parseIssueContracts,
      (List<IssueOption> value) => contracts = value,
    );
    addOptions(
      IssueListCall.otherOrganizations,
      ApiConstants.issueResponsibleOrgFilterPath,
      parseIssueOtherOrganizations,
      (List<IssueOption> value) => otherOrganizations = value,
    );
    addOptions(
      IssueListCall.hods,
      ApiConstants.issueHodFilterPath,
      parseIssueHods,
      (List<IssueOption> value) => hods = value,
    );
    addOptions(
      IssueListCall.departments,
      ApiConstants.issueDepartmentsFilterPath,
      parseIssueDepartments,
      (List<IssueOption> value) => departments = value,
    );
    addOptions(
      IssueListCall.categories,
      ApiConstants.issueCategoryFilterPath,
      parseIssueCategories,
      (List<IssueOption> value) => categories = value,
    );
    addOptions(
      IssueListCall.statuses,
      ApiConstants.issueStatusFilterPath,
      parseIssueStatuses,
      (List<IssueOption> value) => statuses = value,
    );
    if (calls.contains(IssueListCall.issues)) {
      jobs.add(
        _post(ApiConstants.issueListPath, body).then((dynamic data) {
          issues = parseIssueRows(data);
        }),
      );
    }
    await Future.wait<void>(jobs);
    return IssueListSnapshot(
      contracts: contracts,
      otherOrganizations: otherOrganizations,
      hods: hods,
      departments: departments,
      categories: categories,
      statuses: statuses,
      issues: issues,
    );
  }

  Future<IssueFormMaster> getAddIssueFormMaster(String issueId) async {
    final dynamic data = await _post(
      ApiConstants.issueAddFormPath,
      <String, String>{'issue_id': issueId},
    );
    return parseIssueFormMaster(data);
  }

  Future<IssueDetail> getIssueDetail(String issueId) async {
    final dynamic data = await _post(
      ApiConstants.issueDetailPath,
      <String, String>{'issue_id': issueId},
    );
    return parseIssueDetail(data);
  }

  Future<List<IssueFormOption>> fetchIssueFormContracts(
    String projectIdFk,
  ) async {
    final String id = projectIdFk.trim();
    if (id.isEmpty) {
      return const <IssueFormOption>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormContractsPath,
      <String, String>{'project_id_fk': id},
    );
    return parseIssueFormContractsList(data);
  }

  Future<List<String>> fetchIssueFormStructureTypes(String contractIdFk) async {
    final String id = contractIdFk.trim();
    if (id.isEmpty) {
      return const <String>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormStructureTypesPath,
      <String, String>{'contract_id_fk': id},
    );
    return parseIssueStructureTypesList(data);
  }

  Future<List<IssueStructureItem>> fetchIssueFormStructures({
    required String contractIdFk,
    required List<String> structureTypes,
  }) async {
    final String id = contractIdFk.trim();
    if (id.isEmpty) {
      return const <IssueStructureItem>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormStructuresPath,
      <String, dynamic>{
        'contract_id_fk': id,
        'structure_types': structureTypes,
      },
    );
    return parseIssueStructuresList(data);
  }

  Future<List<IssueComponentItem>> fetchIssueFormComponents({
    required String contractIdFk,
    required List<String> structureIds,
  }) async {
    final String id = contractIdFk.trim();
    if (id.isEmpty || structureIds.isEmpty) {
      return const <IssueComponentItem>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormComponentsPath,
      <String, dynamic>{'contract_id_fk': id, 'structure_ids': structureIds},
    );
    return parseIssueComponentsList(data);
  }

  Future<List<IssueFormOption>> fetchIssueFormCategories(
    String contractTypeFk,
  ) async {
    final String type = contractTypeFk.trim();
    if (type.isEmpty) {
      return const <IssueFormOption>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormCategoriesPath,
      <String, String>{'contract_type_fk': type},
    );
    return parseIssueCategoriesList(data);
  }

  Future<List<IssueFormOption>> fetchIssueFormTitles(String categoryFk) async {
    final String category = categoryFk.trim();
    if (category.isEmpty) {
      return const <IssueFormOption>[];
    }
    final dynamic data = await _post(
      ApiConstants.issueFormTitlesPath,
      <String, String>{'category_fk': category},
    );
    return parseIssueTitlesList(data);
  }

  Future<String> addIssue({
    required Map<String, String> fields,
    required List<String> structureTypes,
    required List<String> structureIds,
    required List<IssueComponentItem> components,
    required List<IssueAttachmentUploadItem> attachments,
  }) {
    return _submitIssueMultipart(
      path: ApiConstants.issueAddPath,
      fields: fields,
      structureTypes: structureTypes,
      structureIds: structureIds,
      components: components,
      attachments: attachments,
      fallbackMessage: 'Issue added successfully.',
    );
  }

  Future<String> updateIssue({
    required Map<String, String> fields,
    required List<String> structureTypes,
    required List<String> structureIds,
    required List<IssueComponentItem> components,
    required List<IssueAttachmentUploadItem> attachments,
  }) {
    return _submitIssueMultipart(
      path: ApiConstants.issueUpdatePath,
      fields: fields,
      structureTypes: structureTypes,
      structureIds: structureIds,
      components: components,
      attachments: attachments,
      fallbackMessage: 'Issue has been updated successfully.',
    );
  }

  /// Live-confirmed: `/issue/verify-issue` accepts JSON
  /// (`application/json`) with `{issue_id, verify_action, verification_remarks}`
  /// (string values; `verify_action` is `approve`|`reject`). Response is plain
  /// text or JSON `{ "success": "..." }` — keep `ResponseType.plain`.
  Future<String> verifyIssue({
    required String issueId,
    required String verifyAction,
    required String verificationRemarks,
  }) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.issueVerifyPath,
      data: <String, String>{
        'issue_id': issueId.trim(),
        'verify_action': verifyAction.trim(),
        'verification_remarks': verificationRemarks.trim(),
      },
      options: Options(
        contentType: Headers.jsonContentType,
        responseType: ResponseType.plain,
      ),
    );
    return parseIssueMutationMessage(
      response.data,
      fallback: verifyAction.trim().toLowerCase() == 'approve'
          ? 'Issue approved. It is now Raised.'
          : 'Issue rejected. The person who raised it has been notified.',
    );
  }

  /// Tries `{currentBaseUrl}/ISSUE_FILES/{issueId}/{file}` first, then
  /// `{prodBaseUrl}/ISSUE_FILES/{issueId}/{file}` if different.
  Future<({Uint8List bytes, String fileName})> downloadAttachment({
    required String issueId,
    required String fileName,
  }) async {
    final String raw = fileName.trim();
    if (raw.isEmpty) {
      throw StateError('Attachment file name is missing.');
    }
    final String currentUrl = ApiConstants.issueFileUrl(
      _dio.options.baseUrl,
      issueId,
      raw,
    );
    final String prodUrl = ApiConstants.issueFileUrl(
      ApiHosts.prodBaseUrl,
      issueId,
      raw,
    );
    final List<String> candidates = <String>[
      currentUrl,
      if (prodUrl.isNotEmpty && prodUrl != currentUrl) prodUrl,
    ];
    Object? lastError;
    for (final String url in candidates) {
      try {
        final Response<List<int>> response = await _dio.get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            headers: const <String, String>{'Accept': '*/*'},
          ),
        );
        final List<int>? data = response.data;
        if (data == null || data.isEmpty) {
          continue;
        }
        final Uint8List bytes = Uint8List.fromList(data);
        if (_looksLikeHtml(bytes)) {
          continue;
        }
        final String resolvedName = raw.contains('/') ? p.basename(raw) : raw;
        return (bytes: bytes, fileName: resolvedName);
      } on Object catch (error) {
        lastError = error;
      }
    }
    if (lastError is DioException) {
      throw lastError;
    }
    throw StateError('Could not download attachment "$raw".');
  }

  Future<String> _submitIssueMultipart({
    required String path,
    required Map<String, String> fields,
    required List<String> structureTypes,
    required List<String> structureIds,
    required List<IssueComponentItem> components,
    required List<IssueAttachmentUploadItem> attachments,
    required String fallbackMessage,
  }) async {
    final FormData form = FormData();
    fields.forEach((String key, String value) {
      form.fields.add(MapEntry<String, String>(key, value));
    });
    form.fields.addAll(<MapEntry<String, String>>[
      MapEntry<String, String>(
        'structure_types_json',
        jsonEncode(structureTypes),
      ),
      MapEntry<String, String>('structure_ids_json', jsonEncode(structureIds)),
      MapEntry<String, String>(
        'components_json',
        jsonEncode(
          components
              .map((IssueComponentItem item) => item.toPayloadJson())
              .toList(growable: false),
        ),
      ),
      MapEntry<String, String>(
        'files_json',
        jsonEncode(
          attachments
              .map((IssueAttachmentUploadItem item) => item.toMetadataJson())
              .toList(growable: false),
        ),
      ),
    ]);

    for (final IssueAttachmentUploadItem item in attachments) {
      final String localPath = item.localPath.trim();
      final String name = item.fileName.trim();
      if (localPath.isNotEmpty) {
        form.files.add(
          MapEntry<String, MultipartFile>(
            'issueFiles',
            await MultipartFile.fromFile(
              localPath,
              filename: name.isEmpty ? p.basename(localPath) : name,
            ),
          ),
        );
      } else {
        // Keep existing attachment: empty part named `issueFiles` with
        // filename `"blob"` matching files_json ordering.
        form.files.add(
          MapEntry<String, MultipartFile>(
            'issueFiles',
            MultipartFile.fromBytes(Uint8List(0), filename: 'blob'),
          ),
        );
      }
    }

    final Response<dynamic> response = await _dio.post<dynamic>(
      path,
      data: form,
      options: Options(
        contentType: 'multipart/form-data',
        responseType: ResponseType.plain,
      ),
    );
    return parseIssueMutationMessage(response.data, fallback: fallbackMessage);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      path,
      data: body,
    );
    return response.data;
  }

  bool _looksLikeHtml(Uint8List bytes) {
    final int sampleLen = bytes.length < 128 ? bytes.length : 128;
    final String head = String.fromCharCodes(
      bytes.sublist(0, sampleLen),
    ).trimLeft().toLowerCase();
    return head.startsWith('<!doctype html') || head.startsWith('<html');
  }
}

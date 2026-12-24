import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_dashboard.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_parse.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';

final mailRemoteDataSourceProvider = Provider<MailRemoteDataSource>((ref) {
  return MailRemoteDataSource(ref.watch(dioProvider));
});

/// Web compose multipart: one `mailData` JSON field and N `files` parts.
Future<FormData> buildMailComposeFormData({
  required MailComposePayload payload,
  List<MailComposeAttachment> files = const <MailComposeAttachment>[],
}) async {
  final FormData formData = FormData();
  formData.fields.add(
    MapEntry<String, String>('mailData', jsonEncode(payload.toJson())),
  );
  for (final MailComposeAttachment file in files) {
    final List<int>? bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      continue;
    }
    formData.files.add(
      MapEntry<String, MultipartFile>(
        'files',
        MultipartFile.fromBytes(bytes, filename: file.name),
      ),
    );
  }
  return formData;
}

class MailRemoteDataSource {
  MailRemoteDataSource(this._dio);

  final Dio _dio;

  Future<MailDashboardData> fetchDashboard() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailDashboardPath,
    );
    return parseMailDashboard(response.data);
  }

  Future<List<MailMessage>> fetchInbox() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailInboxPath,
    );
    return parseMailInboxList(response.data);
  }

  Future<List<MailMessage>> fetchDrafts() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailDraftsPath,
    );
    return parseMailDraftList(response.data);
  }

  Future<List<MailMessage>> fetchSent() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailSentPath,
    );
    return parseMailSentList(response.data);
  }

  Future<List<MailMessage>> fetchTrash() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailTrashPath,
    );
    return parseMailTrashList(response.data);
  }

  Future<List<MailMessage>> fetchStarred() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailStarredPath,
    );
    return parseMailStarredList(response.data);
  }

  Future<List<MailLabel>> fetchLabels() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailLabelsPath,
    );
    return parseMailLabels(response.data);
  }

  Future<List<MailMessage>> fetchLabelMails(String labelName) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailLabelMailsPath(labelName),
    );
    return parseMailLabelList(response.data);
  }

  Future<String> setStarred({
    required int mailId,
    required bool starred,
  }) async {
    final Response<dynamic> response = await _dio.put<dynamic>(
      ApiConstants.mailStarPath(mailId),
      data: <String, dynamic>{'starred': starred, 'mailId': mailId},
    );
    return mailApiMessage(response.data) ??
        (starred ? 'Mail starred' : 'Star removed');
  }

  Future<String> markMailRead({
    required int mailId,
    required String userId,
  }) async {
    final String uid = userId.trim();
    if (uid.isEmpty) {
      throw StateError('User id missing; cannot mark mail as read.');
    }
    final Response<dynamic> response = await _dio.put<dynamic>(
      ApiConstants.mailReadPath(mailId, uid),
    );
    return mailApiMessage(response.data) ?? 'Mail marked as read';
  }

  /// Full mail payload from `GET /api/mail/{id}` (draft edit source of truth).
  Future<MailThreadMessage?> fetchMailDetail(int mailId) async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailDetailPath(mailId),
    );
    return parseMailDetail(response.data);
  }

  Future<List<MailThreadMessage>> fetchThread(int mailId) async {
    final Response<dynamic> threadResponse = await _dio.get<dynamic>(
      ApiConstants.mailThreadPath(mailId),
    );
    final List<MailThreadMessage> thread = parseMailThread(threadResponse.data);

    // Thread payloads often omit LOCAL attachments / *UserNames; detail has them.
    try {
      final MailThreadMessage? detail = await fetchMailDetail(mailId);
      return mergeMailDetailIntoThread(thread, detail);
    } on Object {
      return thread;
    }
  }

  Future<({Uint8List bytes, String fileName})> fetchAttachment({
    required int attachmentId,
    required bool preview,
    required String fallbackName,
  }) async {
    if (attachmentId <= 0) {
      throw StateError('Attachment is not available.');
    }
    final String path = preview
        ? ApiConstants.mailAttachmentPath(attachmentId)
        : ApiConstants.mailAttachmentDownloadPath(attachmentId);
    final Response<List<int>> response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError(
        preview
            ? 'Unable to preview this file.'
            : 'Unable to download this file.',
      );
    }
    return (
      bytes: Uint8List.fromList(data),
      fileName: _fileNameFromResponse(response, fallback: fallbackName),
    );
  }

  String _fileNameFromResponse(
    Response<List<int>> response, {
    required String fallback,
  }) {
    final Object? raw = response.headers.value('content-disposition');
    if (raw is! String || raw.trim().isEmpty) {
      return fallback;
    }
    final RegExpMatch? utf8Match = RegExp(
      "filename\\*=UTF-8''([^;]+)",
      caseSensitive: false,
    ).firstMatch(raw);
    if (utf8Match != null) {
      final String encoded = utf8Match.group(1)?.trim() ?? '';
      if (encoded.isNotEmpty) {
        try {
          final String decoded = Uri.decodeComponent(encoded);
          if (decoded.isNotEmpty) {
            return decoded;
          }
        } on Object {
          // Fall through.
        }
      }
    }
    final RegExpMatch? plainMatch = RegExp(
      r'filename="?([^";]+)"?',
      caseSensitive: false,
    ).firstMatch(raw);
    final String? plain = plainMatch?.group(1)?.trim();
    if (plain != null && plain.isNotEmpty) {
      return plain;
    }
    return fallback;
  }

  Future<String> moveToTrash({required int mailId}) async {
    final Response<dynamic> response = await _dio.put<dynamic>(
      ApiConstants.mailTrashActionPath(mailId),
    );
    return mailApiMessage(response.data) ?? 'Mail moved to trash successfully';
  }

  Future<String> restoreMail({required int mailId}) async {
    final Response<dynamic> response = await _dio.put<dynamic>(
      ApiConstants.mailRestorePath(mailId),
    );
    return mailApiMessage(response.data) ?? 'Mail restored successfully';
  }

  Future<String> permanentDelete({required int mailId}) async {
    final Response<dynamic> response = await _dio.delete<dynamic>(
      ApiConstants.mailPermanentDeletePath(mailId),
    );
    return mailApiMessage(response.data) ?? 'Mail deleted permanently';
  }

  Future<List<MailComposeProject>> fetchComposeProjects() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.contractProjectsFilterPath,
    );
    return parseMailComposeProjects(response.data);
  }

  Future<List<MailComposeContract>> fetchComposeContracts(
    String projectId,
  ) async {
    final String id = projectId.trim();
    if (id.isEmpty) {
      return const <MailComposeContract>[];
    }
    final FormData formData = FormData.fromMap(<String, dynamic>{
      'project_id_fk': id,
    });
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.contractListPath,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return parseMailComposeContracts(response.data);
  }

  Future<List<MailRecipient>> fetchRecipientsByContract(
    String contractShortName,
  ) async {
    final String shortName = contractShortName.trim();
    if (shortName.isEmpty) {
      return const <MailRecipient>[];
    }
    final String encoded = Uri.encodeComponent(shortName);
    final Response<dynamic> response = await _dio.get<dynamic>(
      '${ApiConstants.mailRecipientsByContractPath}?contractShortName=$encoded',
    );
    return parseMailRecipients(response.data);
  }

  Future<List<MailRecipient>> searchRecipients(String query) async {
    final String q = query.trim();
    if (q.isEmpty) {
      return const <MailRecipient>[];
    }
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailRecipientsSearchPath,
      queryParameters: <String, dynamic>{'q': q},
    );
    return parseMailRecipients(response.data);
  }

  Future<String> generateReference() async {
    final Response<dynamic> response = await _dio.get<dynamic>(
      ApiConstants.mailGenerateReferencePath,
      options: Options(responseType: ResponseType.plain),
    );
    final String reference = parseMailReference(response.data);
    return reference;
  }

  Future<MailDraftSaveResult> saveDraft({
    required MailComposePayload payload,
    List<MailComposeAttachment> files = const <MailComposeAttachment>[],
    int? draftId,
  }) async {
    final int? id = (draftId != null && draftId > 0) ? draftId : null;
    final FormData data = await buildMailComposeFormData(
      payload: payload,
      files: files,
    );
    final Response<dynamic> response = id == null
        ? await _dio.post<dynamic>(
            ApiConstants.mailDraftPath,
            data: data,
            options: Options(contentType: 'multipart/form-data'),
          )
        : await _dio.put<dynamic>(
            ApiConstants.mailDraftUpdatePath(id),
            data: data,
            options: Options(contentType: 'multipart/form-data'),
          );
    _throwIfMailError(response.data);
    return MailDraftSaveResult(
      draftId: parseMailDraftId(response.data) ?? id,
      message:
          mailApiMessage(response.data) ??
          (id == null
              ? 'Draft saved successfully'
              : 'Draft updated successfully'),
    );
  }

  /// Web flow: `POST /api/mail/send`, or `POST /api/mail/draft/{id}/send`
  /// when a draft already exists. Does not save a draft first.
  Future<String> sendMail({
    required MailComposePayload payload,
    List<MailComposeAttachment> files = const <MailComposeAttachment>[],
    int? draftId,
  }) async {
    final int? id = (draftId != null && draftId > 0) ? draftId : null;
    final String path = id == null
        ? ApiConstants.mailSendPath
        : ApiConstants.mailDraftSendPath(id);
    final Response<dynamic> response = await _dio.post<dynamic>(
      path,
      data: await buildMailComposeFormData(payload: payload, files: files),
      options: Options(contentType: 'multipart/form-data'),
    );
    _throwIfMailError(response.data);
    return mailApiMessage(response.data) ?? 'Mail sent successfully';
  }

  void _throwIfMailError(dynamic data) {
    if (data is! Map) {
      return;
    }
    final dynamic error = data['error'];
    if (error == null) {
      return;
    }
    final String text = error.toString().trim();
    if (text.isEmpty) {
      return;
    }
    throw StateError(text);
  }

  Future<MailLabel> createLabel({
    required String name,
    required String color,
  }) async {
    final Response<dynamic> response = await _dio.post<dynamic>(
      ApiConstants.mailLabelsPath,
      data: <String, dynamic>{'name': name.trim(), 'color': color},
    );
    final List<MailLabel> parsed = parseMailLabels(<dynamic>[response.data]);
    if (parsed.isNotEmpty) {
      return parsed.first;
    }
    return MailLabel(id: 0, name: name.trim(), colorHex: color);
  }
}

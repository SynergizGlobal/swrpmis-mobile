import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/features/mail/data/datasources/mail_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';

MailComposePayload _payload({
  List<int> repositoryDocumentIds = const <int>[],
  List<int> linkedDocumentIds = const <int>[],
}) {
  return MailComposePayload(
    toUserIds: const <String>['PMIS_DA_003'],
    ccUserIds: const <String>['PMIS_SU_010'],
    bccUserIds: const <String>['PMIS_DA_003'],
    subject: 'internal testing',
    body: 'internal dev test',
    projectId: 'P01',
    contractId: 'P01EL02',
    contractShortName: 'dummy',
    referenceId: '',
    category: 'Projects',
    requiredResponse: true,
    targetResponseDate: DateTime(2026, 12, 19),
    correspondenceLetterNo: '',
    priority: 'LOW',
    tags: const <String>[],
    repositoryDocumentIds: repositoryDocumentIds,
    linkedDocumentIds: linkedDocumentIds,
  );
}

void main() {
  test(
    'send FormData with one local file has exactly one files part and empty ids',
    () async {
      final FormData formData = await buildMailComposeFormData(
        payload: _payload(),
        files: const <MailComposeAttachment>[
          MailComposeAttachment(
            name: 'Design_Drawing_Template.xlsx',
            bytes: <int>[1, 2, 3, 4],
          ),
        ],
      );

      expect(
        formData.fields.map((MapEntry<String, String> e) => e.key).toList(),
        <String>['mailData'],
      );
      expect(formData.files, hasLength(1));
      expect(formData.files.single.key, 'files');
      expect(
        formData.files.single.value.filename,
        'Design_Drawing_Template.xlsx',
      );
      expect(
        formData.files.map((MapEntry<String, MultipartFile> e) => e.key),
        isNot(contains('file')),
      );
      expect(
        formData.files.map((MapEntry<String, MultipartFile> e) => e.key),
        isNot(contains('attachments')),
      );

      final Map<String, dynamic> mailData =
          jsonDecode(formData.fields.single.value) as Map<String, dynamic>;
      expect(mailData['repositoryDocumentIds'], isEmpty);
      expect(mailData['linkedDocumentIds'], isEmpty);
    },
  );

  test(
    'send FormData keeps repository ids and still uses one files part',
    () async {
      final FormData formData = await buildMailComposeFormData(
        payload: _payload(repositoryDocumentIds: const <int>[88]),
        files: const <MailComposeAttachment>[
          MailComposeAttachment(
            name: 'Design_Drawing_Template.xlsx',
            bytes: <int>[9, 8, 7],
          ),
        ],
      );

      expect(formData.files, hasLength(1));
      expect(formData.files.single.key, 'files');
      final Map<String, dynamic> mailData =
          jsonDecode(formData.fields.single.value) as Map<String, dynamic>;
      expect(mailData['repositoryDocumentIds'], <int>[88]);
      expect(mailData['linkedDocumentIds'], isEmpty);
    },
  );

  test(
    'fresh send posts once to /api/mail/send and does not save a draft',
    () async {
      final List<RequestOptions> calls = <RequestOptions>[];
      final Dio dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest:
              (RequestOptions options, RequestInterceptorHandler handler) {
                calls.add(options);
                handler.resolve(
                  Response<dynamic>(
                    requestOptions: options,
                    statusCode: 200,
                    data: <String, dynamic>{
                      'message': 'Mail sent successfully',
                    },
                  ),
                );
              },
        ),
      );

      final String message = await MailRemoteDataSource(dio).sendMail(
        payload: _payload(),
        files: const <MailComposeAttachment>[
          MailComposeAttachment(
            name: 'Design_Drawing_Template.xlsx',
            bytes: <int>[1, 2, 3],
          ),
        ],
      );

      expect(message, 'Mail sent successfully');
      expect(calls, hasLength(1));
      expect(calls.single.path, ApiConstants.mailSendPath);
      expect(calls.single.method, 'POST');
      final FormData sent = calls.single.data as FormData;
      expect(sent.files, hasLength(1));
      expect(sent.files.single.key, 'files');
    },
  );

  test('draft send posts once to /api/mail/draft/{id}/send', () async {
    final List<RequestOptions> calls = <RequestOptions>[];
    final Dio dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          calls.add(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{'message': 'Mail sent successfully'},
            ),
          );
        },
      ),
    );

    await MailRemoteDataSource(dio).sendMail(
      payload: _payload(),
      files: const <MailComposeAttachment>[
        MailComposeAttachment(name: 'note.pdf', bytes: <int>[4, 5]),
      ],
      draftId: 449,
    );

    expect(calls, hasLength(1));
    expect(calls.single.path, ApiConstants.mailDraftSendPath(449));
    final FormData sent = calls.single.data as FormData;
    expect(sent.files, hasLength(1));
    expect(sent.files.single.key, 'files');
  });
}

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_actions.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_validation_uploads.dart';

void main() {
  test('get-details paths and multipart names stay distinct', () {
    expect(
      ApiConstants.validationGetDetailsPath,
      '/api/validation/get-details',
    );
    expect(
      ApiConstants.validationUploadSiteImgPath,
      '/api/validation/upload-site-img',
    );
    expect(
      ApiConstants.validationUploadFilePath,
      '/api/validation/upload-file',
    );
    expect(
      ApiConstants.validationViewSiteImagePath,
      '/api/validation/view-site-image',
    );
    expect(ApiConstants.validationViewFilePath, '/api/validation/view-file');
    expect(
      ApiConstants.validationSiteImgDeletePath,
      '/api/validation/site-img-delete',
    );
    expect(
      ApiConstants.validationFileDeletePath,
      '/api/validation/file-delete',
    );
    expect(rfiValidationMultipartValidationId, 'validationId');
    expect(rfiValidationMultipartRfiId, 'rfiId');
    expect(rfiValidationMultipartFiles, 'files');
    expect(rfiValidationMultipartDescription, 'description');
  });

  test('upload form keeps validationId and rfiId unswapped', () {
    final FormData images = rfiValidationUploadFormData(
      validationId: '42',
      rfiId: '105',
      files: <MultipartFile>[
        MultipartFile.fromBytes(<int>[1, 2, 3], filename: 'a.jpg'),
        MultipartFile.fromBytes(<int>[4, 5], filename: 'b.png'),
      ],
    );
    expect(Map<String, String>.fromEntries(images.fields), <String, String>{
      'validationId': '42',
      'rfiId': '105',
    });
    expect(
      images.files.map((MapEntry<String, MultipartFile> e) => e.key).toList(),
      <String>['files', 'files'],
    );

    final FormData files = rfiValidationUploadFormData(
      validationId: '42',
      rfiId: '105',
      files: <MultipartFile>[
        MultipartFile.fromBytes(<int>[9], filename: 'note.pdf'),
      ],
      description: 'site photo cover',
    );
    expect(Map<String, String>.fromEntries(files.fields), <String, String>{
      'validationId': '42',
      'rfiId': '105',
      'description': 'site photo cover',
    });
    expect(
      files.fields.any((MapEntry<String, String> e) => e.key == 'rfiId'),
      isTrue,
    );
    expect(
      files.fields
          .firstWhere((MapEntry<String, String> e) => e.key == 'rfiId')
          .value,
      isNot('42'),
    );
  });

  test('list row ids map onto validationId and rfiId', () {
    final RfiValidationRow row = RfiValidationRow.fromJson(<String, dynamic>{
      'longRfiId': 105,
      'longRfiValidateId': 42,
      'stringRfiId': 'RFI_W_1',
    });
    expect(rfiValidationUploadValidationId(row), '42');
    expect(rfiValidationUploadRfiId(row), '105');
    expect(
      rfiValidationUploadValidationId(row),
      isNot(rfiValidationUploadRfiId(row)),
    );
  });

  test('get-details parses web-style res.data.data envelope', () {
    final RfiValidationDetails details = RfiValidationDetails.fromResponse(
      <String, dynamic>{
        'data': <String, dynamic>{
          'data': <String, dynamic>{
            'rfiNumber': 'RFI_W_MNB_56319_FOUN_OPNF_RNFSHT_0001',
            'rfiCategory': 'WORK',
            'projectName': 'P01',
            'contractName': 'P01EN01',
            'rfiReOpened': true,
            'reopenReason': 'Need better photos',
            'siteImages': <Map<String, dynamic>>[
              <String, dynamic>{'id': 7, 'fileName': 'site.jpg'},
            ],
            'files': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 9,
                'fileName': 'note.pdf',
                'description': 'cover',
              },
            ],
          },
        },
      },
    );

    expect(details.rfiNumber, 'RFI_W_MNB_56319_FOUN_OPNF_RNFSHT_0001');
    expect(details.rfiCategory, 'WORK');
    expect(details.projectName, 'P01');
    expect(details.contractName, 'P01EN01');
    expect(details.rfiReOpened, isTrue);
    expect(details.reopenReason, 'Need better photos');
    expect(details.siteImages, hasLength(1));
    expect(details.siteImages.single.id, '7');
    expect(details.siteImages.single.fileName, 'site.jpg');
    expect(details.files.single.id, '9');
    expect(details.files.single.description, 'cover');
  });

  test('get-details prefers originalFileName and parses upload meta', () {
    final RfiValidationDetails
    details = RfiValidationDetails.fromResponse(<String, dynamic>{
      'siteImages': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 21,
          'originalFileName': '4p.png',
          'uploadedBy': 'Nihal',
          'imageFileName':
              '1af48c6e-e658-46aa-8011-976c6ef6242a_668562cd-b6f7-4dc9-8e34-52eb7354f575.jpg',
          'uploadedAt': <int>[2026, 12, 22, 17, 25, 0, 0],
        },
      ],
      'files': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 33,
          'fileName': '75a38349-02da-4036-a0e4-a83e4ee7f136_WhatsApp.jpeg',
          'description': 'testing developemnt',
          'originalFileName':
              '75a38349-02da-4036-a0e4-a83e4ee7f136_WhatsApp_Image_2026-11-28_at_19.06.04.jpeg',
          'uploadedBy': 'Nihal',
          'uploadedAt': <int>[2026, 12, 22, 17, 29, 0, 0],
        },
      ],
    });

    expect(details.siteImages.single.fileName, '4p.png');
    expect(details.siteImages.single.originalFileName, '4p.png');
    expect(details.siteImages.single.uploadedBy, 'Nihal');
    expect(details.siteImages.single.uploadedAt, '22-12-2026 05:25 PM');
    expect(
      rfiValidationUploadMeta(
        uploadedBy: details.siteImages.single.uploadedBy,
        uploadedAt: details.siteImages.single.uploadedAt,
      ),
      'Nihal · 22-12-2026 05:25 PM',
    );
    expect(
      details.files.single.fileName,
      '75a38349-02da-4036-a0e4-a83e4ee7f136_WhatsApp_Image_2026-11-28_at_19.06.04.jpeg',
    );
    expect(details.files.single.fileName, isNot(contains('.jpeg_WhatsApp')));
    expect(details.files.single.description, 'testing developemnt');
    expect(details.files.single.uploadedBy, 'Nihal');
    expect(details.files.single.uploadedAt, '22-12-2026 05:29 PM');
    expect(
      formatRfiValidationUploadedAt(<int>[2026, 12, 22, 17, 25, 7, 123000000]),
      '22-12-2026 05:25 PM',
    );
  });

  test('upload/delete HTTP 200 with success false is a failure', () {
    expect(
      () => rfiValidationMutationMessage(<String, dynamic>{
        'success': false,
        'message': 'Unable to upload files',
      }, fallback: rfiValidationFilesUploadedMessage),
      throwsA(
        isA<StateError>().having(
          (StateError error) => error.message,
          'message',
          'Unable to upload files',
        ),
      ),
    );
    expect(
      () => rfiValidationMutationMessage(
        '{"success":false,"message":"Unable to delete"}',
        fallback: rfiValidationFileDeletedMessage,
      ),
      throwsA(isA<StateError>()),
    );
    expect(
      rfiValidationMutationMessage(<String, dynamic>{
        'success': true,
        'message': 'Validation files uploaded successfully.',
      }, fallback: 'fallback'),
      'Validation files uploaded successfully.',
    );
    expect(
      rfiValidationMutationMessage(
        null,
        fallback: rfiValidationSiteImagesUploadedMessage,
      ),
      rfiValidationSiteImagesUploadedMessage,
    );
  });

  test('get-details survives missing keys and a single data wrapper', () {
    final RfiValidationDetails empty = RfiValidationDetails.fromResponse(null);
    expect(empty.rfiNumber, isEmpty);
    expect(empty.siteImages, isEmpty);
    expect(empty.files, isEmpty);
    expect(empty.rfiReOpened, isFalse);

    final RfiValidationDetails nested = RfiValidationDetails.fromResponse(
      <String, dynamic>{
        'data': <String, dynamic>{
          'rfiCategory': 'MATERIAL',
          'projectName': 'Bridge',
        },
      },
    );
    expect(nested.rfiCategory, 'MATERIAL');
    expect(nested.projectName, 'Bridge');
    expect(nested.contractName, isEmpty);
    expect(nested.siteImages, isEmpty);
  });

  test('site image names allow jpg jpeg png only', () {
    expect(rfiValidationAllowedSiteImageName('a.JPG'), isTrue);
    expect(rfiValidationAllowedSiteImageName('b.jpeg'), isTrue);
    expect(rfiValidationAllowedSiteImageName('c.png'), isTrue);
    expect(rfiValidationAllowedSiteImageName('d.heic'), isFalse);
    expect(rfiValidationAllowedSiteImageName('e.pdf'), isFalse);
    expect(rfiValidationAllowedSupportFileName('note.pdf'), isTrue);
    expect(rfiValidationAllowedSupportFileName('photo.JPEG'), isTrue);
    expect(rfiValidationAllowedSupportFileName('sheet.xlsx'), isFalse);
    expect(rfiValidationAllowedSiteImagePick(name: 'camera_capture'), isFalse);
    expect(
      rfiValidationAllowedSiteImagePick(
        name: 'camera_capture',
        mimeType: 'image/jpeg',
      ),
      isTrue,
    );
    expect(
      rfiValidationAllowedSiteImagePick(
        name: 'camera_capture',
        bytes: <int>[0xFF, 0xD8, 0xFF, 0xE0],
      ),
      isTrue,
    );
    expect(
      rfiValidationAllowedSiteImagePick(
        name: 'clip.heic',
        mimeType: 'image/jpeg',
      ),
      isFalse,
    );
    expect(rfiValidationFileTypeBadge('4p.png', siteImage: true), 'IMG');
    expect(rfiValidationFileTypeBadge('note.pdf'), 'PDF');
    expect(rfiValidationFileSizeLabel(183091), '178.8 KB');
    expect(
      rfiValidationPendingCountLabel(count: 2, images: true),
      '2 images ready to upload',
    );
    expect(
      rfiValidationUploadActionLabel(count: 2, images: false),
      'Upload 2 Files',
    );
    expect(
      rfiValidationCommentRequired(RfiValidationDecision.approve),
      isFalse,
    );
    expect(rfiValidationCommentRequired(RfiValidationDecision.reject), isTrue);
    expect(rfiValidationCommentRequired(RfiValidationDecision.rectify), isTrue);
    expect(
      rfiValidationHasPendingUploads(pendingImageCount: 1, pendingFileCount: 0),
      isTrue,
    );
  });
}

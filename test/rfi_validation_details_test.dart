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

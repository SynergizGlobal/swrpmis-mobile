import 'dart:convert';

import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_report.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_log_links.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';

class RfiLogReport {
  const RfiLogReport({
    required this.details,
    required this.workDetails,
    required this.measurements,
    required this.checklistItems,
    required this.enclosurePaths,
    required this.attachmentPaths,
    this.enclosures = const <RfiValidationEnclosureFile>[],
    this.attachments = const <RfiValidationAttachment>[],
    this.materialDetails = const <RfiValidationMaterialDetail>[],
    this.validationList = const <RfiValidationHistoryRow>[],
    this.validationSiteImages = const <RfiValidationSiteImage>[],
    this.validationSupportFiles = const <RfiValidationSupportFile>[],
  });

  final RfiLogReportDetails details;
  final List<RfiLogWorkDetail> workDetails;
  final List<RfiLogMeasurement> measurements;
  final List<RfiLogChecklistItem> checklistItems;
  final List<String> enclosurePaths;
  final List<String> attachmentPaths;
  final List<RfiValidationEnclosureFile> enclosures;
  final List<RfiValidationAttachment> attachments;
  final List<RfiValidationMaterialDetail> materialDetails;
  final List<RfiValidationHistoryRow> validationList;
  final List<RfiValidationSiteImage> validationSiteImages;
  final List<RfiValidationSupportFile> validationSupportFiles;

  bool get lacksValidationAttachments => validationList.every(
    (RfiValidationHistoryRow row) => !row.hasAttachments,
  );

  RfiLogReport copyWith({
    List<RfiValidationMaterialDetail>? materialDetails,
    List<RfiValidationHistoryRow>? validationList,
  }) {
    return RfiLogReport(
      details: details,
      workDetails: workDetails,
      measurements: measurements,
      checklistItems: checklistItems,
      enclosurePaths: enclosurePaths,
      attachmentPaths: attachmentPaths,
      enclosures: enclosures,
      attachments: attachments,
      materialDetails: materialDetails ?? this.materialDetails,
      validationList: validationList ?? this.validationList,
      validationSiteImages: validationSiteImages,
      validationSupportFiles: validationSupportFiles,
    );
  }

  bool get hasEnclosures =>
      enclosures.isNotEmpty ||
      attachments.isNotEmpty ||
      enclosurePaths.isNotEmpty ||
      attachmentPaths.isNotEmpty;

  List<RfiLogChecklistGroup> get checklistGroups {
    final Map<String, List<RfiLogChecklistItem>> grouped =
        <String, List<RfiLogChecklistItem>>{};
    for (final RfiLogChecklistItem item in checklistItems) {
      grouped
          .putIfAbsent(
            '${item.enclosureName}\u0000${item.rfiDescription}\u0000${item.gradeOfConcrete}',
            () => <RfiLogChecklistItem>[],
          )
          .add(item);
    }
    return grouped.entries
        .map((MapEntry<String, List<RfiLogChecklistItem>> entry) {
          final RfiLogChecklistItem first = entry.value.first;
          return RfiLogChecklistGroup(
            enclosureName: first.enclosureName,
            rfiDescription: first.rfiDescription,
            gradeOfConcrete: first.gradeOfConcrete,
            items: entry.value,
          );
        })
        .toList(growable: false);
  }

  factory RfiLogReport.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> root = _unwrapMap(json);
    final Map<String, dynamic> details = _asMap(
      root['reportDetails'] ?? root['reportDetail'],
    );
    return RfiLogReport(
      details: RfiLogReportDetails.fromJson(details.isEmpty ? root : details),
      workDetails: _asList(root['workDetails'] ?? details['workDetails'])
          .whereType<Map>()
          .map(
            (Map item) =>
                RfiLogWorkDetail.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(growable: false),
      measurements: _measurements(
        root['measurementDetails'] ?? details['measurementDetails'],
      ),
      checklistItems: _checklistItems(
        root['checklistItems'] ?? details['checklistItems'],
      ),
      enclosurePaths: _paths(root['enclosures'] ?? details['enclosures']),
      attachmentPaths: _attachmentPaths(
        details['attachments'] ?? root['attachments'],
      ),
      enclosures: _enclosures(root['enclosures'] ?? details['enclosures']),
      attachments: _attachments(details['attachments'] ?? root['attachments']),
      materialDetails: _materialDetails(
        root['materialDetails'] ?? details['materialDetails'],
      ),
      validationList: _validationHistory(
        root['validationList'] ??
            details['validationList'] ??
            root['rfiValidationList'] ??
            details['rfiValidationList'] ??
            root['validations'] ??
            details['validations'],
      ),
      validationSiteImages: parseRfiValidationSiteImages(
        root['siteImages'] ?? details['siteImages'],
      ),
      validationSupportFiles: parseRfiValidationSupportFiles(
        root['files'] ??
            root['validationFiles'] ??
            details['files'] ??
            details['validationFiles'],
      ),
    );
  }
}

class RfiLogChecklistGroup {
  const RfiLogChecklistGroup({
    required this.enclosureName,
    required this.items,
    this.rfiDescription = '',
    this.gradeOfConcrete = '',
  });

  final String enclosureName;
  final String rfiDescription;
  final String gradeOfConcrete;
  final List<RfiLogChecklistItem> items;

  String titleFor(String rfiDescription) {
    final String name = enclosureName.trim();
    final String description = rfiDescription.trim();
    if (name.isEmpty) {
      return description;
    }
    if (description.isEmpty) {
      return name;
    }
    return '$name / $description';
  }
}

class RfiLogReportDetails {
  const RfiLogReportDetails({
    required this.rfiStatus,
    required this.engineerAuthority,
    required this.rfiId,
    required this.dateOfCreation,
    required this.project,
    required this.contract,
    required this.contractId,
    required this.structureType,
    required this.structure,
    required this.component,
    required this.element,
    required this.activity,
    required this.rfiDescription,
    required this.rfiCategory,
    required this.typeOfRfi,
    required this.enclosures,
    required this.contractor,
    required this.contractorRepresentative,
    required this.clientRepresentative,
    required this.chainage,
    required this.chainageFrom,
    required this.chainageTo,
    this.layer = '',
    required this.proposedDateOfInspection,
    required this.proposedInspectionTime,
    required this.conInspDate,
    required this.conInspTime,
    required this.enggInspDate,
    required this.descriptionByContractor,
    required this.conLocation,
    required this.clientLocation,
    required this.typeOfTest,
    required this.testStatus,
    required this.dyHodUserName,
    required this.validationStatus,
    required this.remarks,
    required this.validationComments,
    required this.selfieContractor,
    required this.selfieClient,
    required this.testSiteDocumentsContractor,
    this.fddTestPitNos = '',
    this.fieldCompactionPercentage = '',
    this.manpowerDeployment = '',
    this.mpDeploymentDetails = '',
    this.clearActualsRejectedUserName = '',
    this.clearActualsRejectedReason = '',
    this.isRfiReOpened = false,
    this.rfiRaisedBy = '',
    this.rfiInspectedBy = '',
    this.rfiVerifiedBy = '',
    this.conInspComment = '',
    this.enggInspComment = '',
    this.imagesUploadedByClient = const <String>[],
    this.imagesUploadedByContractor = const <String>[],
    this.conSupportFiles = const <RfiValidationAttachment>[],
    this.enggSupportFiles = const <RfiValidationAttachment>[],
  });

  final String rfiStatus;

  /// Authority Engineer (replaces former Consultant on log report APIs).
  final String engineerAuthority;
  final String rfiId;
  final String dateOfCreation;
  final String project;
  final String contract;
  final String contractId;
  final String structureType;
  final String structure;
  final String component;
  final String element;
  final String activity;
  final String rfiDescription;
  final String rfiCategory;
  final String typeOfRfi;
  final String enclosures;
  final String contractor;
  final String contractorRepresentative;
  final String clientRepresentative;
  final String chainage;
  final String chainageFrom;
  final String chainageTo;

  /// Work Blanketing/Earthwork layer when the log API returns it.
  final String layer;
  final String proposedDateOfInspection;
  final String proposedInspectionTime;
  final String conInspDate;
  final String conInspTime;
  final String enggInspDate;
  final String descriptionByContractor;
  final String conLocation;
  final String clientLocation;
  final String typeOfTest;
  final String testStatus;
  final String dyHodUserName;
  final String validationStatus;
  final String remarks;
  final String validationComments;
  final String selfieContractor;
  final String selfieClient;
  final String testSiteDocumentsContractor;
  final String fddTestPitNos;
  final String fieldCompactionPercentage;
  final String manpowerDeployment;
  final String mpDeploymentDetails;
  final String clearActualsRejectedUserName;
  final String clearActualsRejectedReason;
  final bool isRfiReOpened;
  final String rfiRaisedBy;
  final String rfiInspectedBy;
  final String rfiVerifiedBy;
  final String conInspComment;
  final String enggInspComment;
  final List<String> imagesUploadedByClient;
  final List<String> imagesUploadedByContractor;
  final List<RfiValidationAttachment> conSupportFiles;
  final List<RfiValidationAttachment> enggSupportFiles;

  List<String> get contractorSelfiePaths =>
      splitRfiValidationPaths(selfieContractor);
  List<String> get clientSelfiePaths => splitRfiValidationPaths(selfieClient);

  /// Non-empty earthwork/blanketing inspection detail pairs for preview/PDF.
  List<(String, String)> get earthworkDetailPairs {
    final List<(String, String)> pairs = <(String, String)>[];
    void add(String label, String value) {
      final String text = value.trim();
      if (text.isNotEmpty) {
        pairs.add((label, text));
      }
    }

    add('FDD Test Pit Nos', fddTestPitNos);
    add('Field Compaction (%)', fieldCompactionPercentage);
    add('Manpower Deployment', manpowerDeployment);
    add('M&P Deployment Details', mpDeploymentDetails);
    return pairs;
  }

  String get statusText {
    if (isRfiReOpened) {
      return 'REOPENED';
    }
    if (rfiStatus.isEmpty) {
      return '';
    }
    final String upper = rfiStatus.trim().toUpperCase();
    if (upper == 'REOPENED') {
      return 'REOPENED';
    }
    if (upper == 'REJECTED') {
      return 'Rejected (Actuals Cleared)';
    }
    return rfiStatus.replaceAll('_', ' ');
  }

  String get scheduledText {
    final String date = proposedDateOfInspection.trim();
    final String time = proposedInspectionTime.trim();
    if (date.isEmpty) {
      return time;
    }
    if (time.isEmpty) {
      return date;
    }
    return '$date $time';
  }

  String get chainageText {
    if (chainage.isNotEmpty) {
      return chainage;
    }
    if (chainageFrom.isNotEmpty && chainageTo.isNotEmpty) {
      return '$chainageFrom–$chainageTo';
    }
    if (chainageFrom.isNotEmpty) {
      return chainageFrom;
    }
    return chainageTo;
  }

  /// Part-I style Work location line when structure + chainage fields exist.
  String get workLocationDetailsLine {
    final String category = rfiCategory.trim().toUpperCase();
    if (category != 'WORK' && category.isNotEmpty) {
      return '';
    }
    final String key = structureType
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
    final bool withChainage =
        key == 'earthwork' ||
        key == 'blanketing' ||
        key == 'tunnel' ||
        key == 'trackwork';
    if (!withChainage) {
      return '';
    }
    final String layerPart = _displayedLayer(layer);
    if (key == 'earthwork' || key == 'blanketing') {
      return <String>[
        structureType,
        structure,
        component,
        element,
        chainageFrom,
        chainageTo,
        layerPart,
        rfiDescription,
      ].join('/');
    }
    return <String>[
      structureType,
      structure,
      component,
      element,
      chainageFrom,
      chainageTo,
      rfiDescription,
    ].join('/');
  }

  static String _displayedLayer(String layer) {
    final String text = layer.trim();
    if (text.isEmpty) {
      return '';
    }
    final RegExpMatch? labeled = RegExp(
      r'^Layer\s+(\d+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (labeled != null) {
      return labeled.group(1)!;
    }
    return text;
  }

  bool get selfieContractorIsUrl => RfiStoredFile.isHttpUrl(selfieContractor);

  bool get selfieClientIsUrl => RfiStoredFile.isHttpUrl(selfieClient);

  factory RfiLogReportDetails.fromJson(Map<String, dynamic> json) {
    return RfiLogReportDetails(
      rfiStatus: _text(json['rfiStatus']),
      engineerAuthority: _firstText(json, const <String>[
        'engineerAuthority',
        'authorityEngineer',
        'consultant',
      ]),
      rfiId: _text(json['rfiId']),
      dateOfCreation: _text(json['dateOfCreation']),
      project: _text(json['project']),
      contract: _text(json['contract']),
      contractId: _text(json['contractId']),
      structureType: _text(json['structureType']),
      structure: _text(json['structure']),
      component: _text(json['component']),
      element: _text(json['element']),
      activity: _text(json['activity']),
      rfiDescription: _text(json['rfiDescription']),
      rfiCategory: _text(json['rfiCategory']),
      typeOfRfi: _text(json['typeOfRfi']),
      enclosures: _text(json['enclosures']),
      contractor: _text(json['contractor']),
      contractorRepresentative: _text(json['contractorRepresentative']),
      clientRepresentative: _text(json['clientRepresentative']),
      chainage: _text(json['chainage']),
      chainageFrom: _firstText(json, const <String>[
        'chainageFrom',
        'fromChainage',
        'chainage_from',
        'from',
      ]),
      chainageTo: _firstText(json, const <String>[
        'chainageTo',
        'toChainage',
        'chainage_to',
        'to',
      ]),
      layer: _text(json['layer']),
      proposedDateOfInspection: _text(json['proposedDateOfInspection']),
      proposedInspectionTime: _text(json['proposedInspectionTime']),
      conInspDate: _text(json['conInspDate']),
      conInspTime: _text(json['conInspTime']),
      enggInspDate: _text(json['enggInspDate']),
      descriptionByContractor: _text(json['descriptionByContractor']),
      conLocation: _text(json['conLocation']),
      clientLocation: _text(json['clientLocation']),
      typeOfTest: _text(json['typeOfTest']),
      testStatus: _text(json['testStatus']),
      dyHodUserName: _text(json['dyHodUserName']),
      validationStatus: _text(json['validationStatus']),
      remarks: _text(json['remarks']),
      validationComments: _text(json['validationComments']),
      selfieContractor: _text(json['selfieContractor']),
      selfieClient: _text(json['selfieClient']),
      testSiteDocumentsContractor: _text(json['testSiteDocumentsContractor']),
      fddTestPitNos: _text(json['fddTestPitNos']),
      fieldCompactionPercentage: _text(json['fieldCompactionPercentage']),
      manpowerDeployment: _text(json['manpowerDeployment']),
      mpDeploymentDetails: _text(json['mpDeploymentDetails']),
      clearActualsRejectedUserName: _text(json['clearActualsRejectedUserName']),
      clearActualsRejectedReason: _text(json['clearActualsRejectedReason']),
      isRfiReOpened: _bool(json['isRfiReOpened'] ?? json['isRfiReopened']),
      rfiRaisedBy: _firstText(json, const <String>[
        'rfiRaisedByName',
        'rfiRaisedBy',
        'raisedBy',
        'rfiCreatedBy',
        'createdBy',
      ]),
      rfiInspectedBy: _firstText(json, const <String>[
        'inspectedByName',
        'rfiInspectedBy',
        'inspectedBy',
      ]),
      rfiVerifiedBy: _firstText(json, const <String>[
        'verifiedByName',
        'rfiVerifiedBy',
        'verifiedBy',
      ]),
      conInspComment: _text(json['conInspComment']),
      enggInspComment: _text(json['enggInspComment']),
      imagesUploadedByClient: _imagePaths(json['imagesUploadedByClient']),
      imagesUploadedByContractor: _imagePaths(
        json['imagesUploadedByContractor'],
      ),
      conSupportFiles: _supportDocs(json['conSupportFilePaths']),
      enggSupportFiles: _supportDocs(json['enggSupportFilePaths']),
    );
  }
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

class RfiLogWorkDetail {
  const RfiLogWorkDetail({
    required this.activityName,
    required this.unit,
    required this.scope,
    required this.completedTillDate,
    required this.inspectionQuantity,
  });

  final String activityName;
  final String unit;
  final String scope;
  final String completedTillDate;
  final String inspectionQuantity;

  factory RfiLogWorkDetail.fromJson(Map<String, dynamic> json) {
    return RfiLogWorkDetail(
      activityName: _text(json['activityName'] ?? json['activity']),
      unit: _text(json['unit'] ?? json['units']),
      scope: rfiLogQuantityText(json['scope']),
      completedTillDate: rfiLogQuantityText(
        json['completedTillDate'] ?? json['completedTill'],
      ),
      inspectionQuantity: rfiLogQuantityText(
        json['inspectionQuantity'] ?? json['inspectionQty'],
      ),
    );
  }
}

class RfiLogMeasurement {
  const RfiLogMeasurement({
    required this.component,
    required this.element,
    required this.activityName,
    required this.description,
    required this.measurementType,
    required this.units,
    required this.length,
    required this.breadth,
    required this.height,
    required this.weight,
    required this.count,
    required this.totalQty,
  });

  final String component;
  final String element;
  final String activityName;
  final String description;
  final String measurementType;
  final String units;
  final String length;
  final String breadth;
  final String height;
  final String weight;
  final String count;
  final String totalQty;

  factory RfiLogMeasurement.fromJson(Map<String, dynamic> json) {
    return RfiLogMeasurement(
      component: _text(json['component']),
      element: _text(json['element']),
      activityName: _text(json['activityName'] ?? json['activity']),
      description: _text(json['description'] ?? json['desc']),
      measurementType: _text(json['measurementType'] ?? json['type']),
      units: _text(json['units'] ?? json['unit']),
      length: rfiLogQuantityText(json['l'] ?? json['length']),
      breadth: rfiLogQuantityText(json['b'] ?? json['breadth']),
      height: rfiLogQuantityText(json['h'] ?? json['height']),
      weight: rfiLogQuantityText(json['weight']),
      count: rfiLogQuantityText(
        json['no'] ?? json['count'] ?? json['noOfItems'],
      ),
      totalQty: rfiLogQuantityText(json['totalQty'] ?? json['totalQuantity']),
    );
  }
}

class RfiLogChecklistItem {
  const RfiLogChecklistItem({
    required this.enclosureName,
    required this.checklistDescription,
    required this.conStatus,
    required this.aeStatus,
    required this.contractorRemark,
    required this.aeRemark,
    this.rfiDescription = '',
    this.gradeOfConcrete = '',
  });

  final String enclosureName;
  final String rfiDescription;
  final String gradeOfConcrete;
  final String checklistDescription;
  final String conStatus;
  final String aeStatus;
  final String contractorRemark;
  final String aeRemark;

  factory RfiLogChecklistItem.fromJson(Map<String, dynamic> json) {
    return RfiLogChecklistItem(
      enclosureName: _text(json['enclosureName']),
      rfiDescription: _text(json['rfiDescription']),
      gradeOfConcrete: _text(json['gradeOfConcrete']),
      checklistDescription: _text(
        json['checklistDescription'] ?? json['description'],
      ),
      conStatus: _text(json['conStatus'] ?? json['contractorStatus']),
      aeStatus: _text(json['aeStatus']),
      contractorRemark: _text(
        json['contractorRemark'] ??
            json['contractorRemarks'] ??
            json['conRemark'],
      ),
      aeRemark: _text(json['aeRemark'] ?? json['aeRemarks']),
    );
  }
}

String rfiLogQuantityText(Object? value) {
  if (value == null) {
    return '';
  }
  if (value is num) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return '';
  }
  final num? parsed = num.tryParse(text);
  if (parsed == null) {
    return text;
  }
  if (parsed == parsed.roundToDouble()) {
    return parsed.toInt().toString();
  }
  return text;
}

String rfiLogPdfText(String value) {
  final String text = value.trim();
  if (text.isEmpty) {
    return RfiLogLinks.pdfBlank;
  }
  return text;
}

String rfiLogDialogText(
  String value, {
  String empty = RfiLogLinks.dialogBlank,
}) {
  final String text = value.trim();
  if (text.isEmpty) {
    return empty;
  }
  return text;
}

Map<String, dynamic> _unwrapMap(Map<String, dynamic> json) {
  if (json.containsKey('reportDetails') || json.containsKey('checklistItems')) {
    return json;
  }
  final Object? nested = json['data'] ?? json['result'];
  if (nested is Map) {
    return Map<String, dynamic>.from(nested);
  }
  return json;
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

List<dynamic> _asList(Object? value) {
  if (value is List) {
    return value;
  }
  if (value is Map) {
    return <dynamic>[value];
  }
  return const <dynamic>[];
}

List<RfiValidationMaterialDetail> _materialDetails(Object? value) {
  return _asList(value)
      .whereType<Map>()
      .map(
        (Map item) => RfiValidationMaterialDetail.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
      .toList(growable: false);
}

List<RfiValidationHistoryRow> _validationHistory(Object? value) {
  return _asList(value)
      .whereType<Map>()
      .map(
        (Map item) =>
            RfiValidationHistoryRow.fromJson(Map<String, dynamic>.from(item)),
      )
      .toList(growable: false);
}

List<RfiLogMeasurement> _measurements(Object? value) {
  final List<RfiLogMeasurement> rows = <RfiLogMeasurement>[];
  for (final Object? item in _asList(value)) {
    if (item is Map) {
      rows.add(RfiLogMeasurement.fromJson(Map<String, dynamic>.from(item)));
    }
  }
  return rows;
}

List<RfiLogChecklistItem> _checklistItems(Object? value) {
  final List<RfiLogChecklistItem> items = <RfiLogChecklistItem>[];
  for (final Object? item in _asList(value)) {
    if (item is! Map) {
      continue;
    }
    final Map<String, dynamic> map = Map<String, dynamic>.from(item);
    final Object? nested = map['checklist'];
    if (nested is List) {
      for (final Object? row in nested) {
        if (row is! Map) {
          continue;
        }
        final Map<String, dynamic> rowMap = Map<String, dynamic>.from(row);
        items.add(
          RfiLogChecklistItem.fromJson(<String, dynamic>{
            ...rowMap,
            'enclosureName': map['enclosureName'] ?? rowMap['enclosureName'],
            'rfiDescription': map['rfiDescription'] ?? rowMap['rfiDescription'],
            'gradeOfConcrete': _text(map['gradeOfConcrete']).isEmpty
                ? rowMap['gradeOfConcrete']
                : map['gradeOfConcrete'],
          }),
        );
      }
      continue;
    }
    items.add(RfiLogChecklistItem.fromJson(map));
  }
  return items;
}

List<RfiValidationEnclosureFile> _enclosures(Object? value) {
  return _asList(value)
      .whereType<Map>()
      .map(
        (Map item) => RfiValidationEnclosureFile.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
      .where(
        (RfiValidationEnclosureFile enclosure) => enclosure.file.isNotEmpty,
      )
      .toList(growable: false);
}

List<RfiValidationAttachment> _attachments(Object? value) {
  final List<RfiValidationAttachment> out = <RfiValidationAttachment>[];
  for (final Object? item in _asList(value)) {
    if (item is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(item);
      final String fileName = _text(
        map['fileName'] ?? map['file'] ?? map['filePath'] ?? map['name'],
      );
      if (fileName.isEmpty) {
        continue;
      }
      out.add(
        RfiValidationAttachment(
          fileName: fileName,
          description: _text(map['description'] ?? map['desc']),
        ),
      );
      continue;
    }
    final String fileName = _text(item);
    if (fileName.isNotEmpty) {
      out.add(RfiValidationAttachment(fileName: fileName, description: ''));
    }
  }
  return out;
}

List<String> _attachmentPaths(Object? value) {
  final List<String> names = _attachments(value)
      .map((RfiValidationAttachment item) => item.fileName)
      .where((String name) => name.isNotEmpty)
      .toList(growable: false);
  if (names.isNotEmpty) {
    return names;
  }
  return _paths(value);
}

List<String> _imagePaths(Object? value) {
  if (value is List) {
    return _paths(value);
  }
  return splitRfiValidationPaths(_text(value));
}

/// `conSupportFilePaths` / `enggSupportFilePaths`: a JSON array of
/// `{filePath, documentsDescription}`, or a comma-separated path list.
List<RfiValidationAttachment> _supportDocs(Object? value) {
  Object? raw = value;
  if (raw is String) {
    final String text = _text(raw);
    if (text.isEmpty) {
      return const <RfiValidationAttachment>[];
    }
    if (text.startsWith('[') || text.startsWith('{')) {
      try {
        raw = jsonDecode(text);
      } on Object {
        return const <RfiValidationAttachment>[];
      }
    } else {
      raw = splitRfiValidationPaths(text);
    }
  }
  final List<RfiValidationAttachment> out = <RfiValidationAttachment>[];
  for (final Object? item in _asList(raw)) {
    if (item is Map) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(item);
      final String fileName = _text(
        map['filePath'] ?? map['file'] ?? map['fileName'] ?? map['path'],
      );
      if (fileName.isEmpty) {
        continue;
      }
      out.add(
        RfiValidationAttachment(
          fileName: fileName,
          description: _text(
            map['documentsDescription'] ??
                map['description'] ??
                map['documentDescription'],
          ),
        ),
      );
      continue;
    }
    final String fileName = _text(item);
    if (fileName.isNotEmpty) {
      out.add(RfiValidationAttachment(fileName: fileName, description: ''));
    }
  }
  return out;
}

List<String> _paths(Object? value) {
  final List<String> paths = <String>[];
  void add(Object? raw) {
    final String text = _text(raw);
    if (text.isNotEmpty) {
      paths.add(text);
    }
  }

  if (value is List) {
    for (final Object? item in value) {
      if (item is Map) {
        final Map<String, dynamic> map = Map<String, dynamic>.from(item);
        add(map['filePath'] ?? map['file'] ?? map['path']);
      } else {
        add(item);
      }
    }
    return paths;
  }
  if (value is Map) {
    add(
      Map<String, dynamic>.from(value)['filePath'] ??
          Map<String, dynamic>.from(value)['file'],
    );
    return paths;
  }
  add(value);
  return paths;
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

String _firstText(Map<String, dynamic> json, List<String> keys) {
  for (final String key in keys) {
    final String text = _text(json[key]);
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '';
}

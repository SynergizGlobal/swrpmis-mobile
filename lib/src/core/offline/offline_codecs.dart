import 'package:swr_pmis_mobile/src/features/quality_test_register/domain/quality_test_register_list.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_catalog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_catalog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_validation_row.dart';

Map<String, dynamic> encodeInspectionCatalog(RfiInspectionCatalog catalog) {
  return <String, dynamic>{
    'categories': catalog.categories.map(_option).toList(),
    'projects': catalog.projects.map(_option).toList(),
    'contracts': catalog.contracts.map(_option).toList(),
    'structureTypes': catalog.structureTypes.map(_option).toList(),
    'structures': catalog.structures.map(_option).toList(),
    'items': catalog.items.map(_option).toList(),
    'materials': catalog.materials.map(_option).toList(),
    'qualitySafety': catalog.qualitySafety.map(_option).toList(),
    'rows': catalog.rows.map(_inspectionRow).toList(),
  };
}

RfiInspectionCatalog decodeInspectionCatalog(Map<String, dynamic> json) {
  return RfiInspectionCatalog(
    categories: _options(json['categories']),
    projects: _options(json['projects']),
    contracts: _options(json['contracts']),
    structureTypes: _options(json['structureTypes']),
    structures: _options(json['structures']),
    items: _options(json['items']),
    materials: _options(json['materials']),
    qualitySafety: _options(json['qualitySafety']),
    rows: _list(json['rows'])
        .map(
          (Map<String, dynamic> row) => RfiInspectionRow(
            id: _int(row['id']),
            rfiId: _text(row['rfiId']),
            rfiCategory: _text(row['rfiCategory']),
            projectName: _text(row['projectName']),
            contractName: _text(row['contractName']),
            contractId: _text(row['contractId']),
            structure: _text(row['structure']),
            structureType: _text(row['structureType']),
            element: _text(row['element']),
            description: _text(row['description']),
            contractor: _text(row['contractor']),
            assignedPersonClient: _text(row['assignedPersonClient']),
            dateOfSubmission: _text(row['dateOfSubmission']),
            dateOfInspection: _text(row['dateOfInspection']),
            timeOfInspection: _text(row['timeOfInspection']),
            contractorSubmittedOn: _text(row['contractorSubmittedOn']),
            measurementType: _text(row['measurementType']),
            totalQty: _double(row['totalQty']),
            status: _text(row['status']),
            inspectionStatus: _text(row['inspectionStatus']),
            action: _text(row['action']),
          ),
        )
        .toList(growable: false),
  );
}

Map<String, dynamic> encodeValidationCatalog(RfiValidationCatalog catalog) {
  return <String, dynamic>{
    'isValidator': catalog.isValidator,
    'categories': catalog.categories.map(_option).toList(),
    'projects': catalog.projects.map(_option).toList(),
    'contracts': catalog.contracts.map(_option).toList(),
    'rows': catalog.rows
        .map(
          (RfiValidationRow row) => <String, dynamic>{
            'rfiCategory': row.rfiCategory,
            'stringRfiId': row.stringRfiId,
            'longRfiId': row.longRfiId,
            'longRfiValidateId': row.longRfiValidateId,
            'status': row.status,
            'remarks': row.remarks,
            'comment': row.comment,
            'valdationAuth': row.valdationAuth,
            'projectName': row.projectName,
            'contractName': row.contractName,
          },
        )
        .toList(),
  };
}

RfiValidationCatalog decodeValidationCatalog(Map<String, dynamic> json) {
  return RfiValidationCatalog(
    isValidator: json['isValidator'] == true,
    categories: _options(json['categories']),
    projects: _options(json['projects']),
    contracts: _options(json['contracts']),
    rows: _list(json['rows'])
        .map(
          (Map<String, dynamic> row) => RfiValidationRow(
            rfiCategory: _nullable(row['rfiCategory']),
            stringRfiId: _nullable(row['stringRfiId']),
            longRfiId: _nullable(row['longRfiId']),
            longRfiValidateId: _int(row['longRfiValidateId']),
            status: _nullable(row['status']),
            remarks: _nullable(row['remarks']),
            comment: _nullable(row['comment']),
            valdationAuth: _nullable(row['valdationAuth']),
            projectName: _nullable(row['projectName']),
            contractName: _nullable(row['contractName']),
          ),
        )
        .toList(growable: false),
  );
}

Map<String, dynamic> encodeQualitySnapshot(QualityTestRegisterSnapshot snapshot) {
  return <String, dynamic>{
    'total': snapshot.total,
    'projects': snapshot.projects.map(_qualityOption).toList(),
    'sections': snapshot.sections.map(_qualityOption).toList(),
    'contracts': snapshot.contracts.map(_qualityOption).toList(),
    'materials': snapshot.materials.map(_qualityOption).toList(),
    'rows': snapshot.rows
        .map(
          (QualityTestObligationRow row) => <String, dynamic>{
            'id': row.id,
            'obligationCode': row.obligationCode,
            'projectId': row.projectId,
            'projectName': row.projectName,
            'sectionName': row.sectionName,
            'contractId': row.contractId,
            'contractName': row.contractName,
            'materialCode': row.materialCode,
            'materialName': row.materialName,
            'testName': row.testName,
            'frequencyBasis': row.frequencyBasis,
            'generatedFrom': row.generatedFrom,
            'obligationBasisCoverage': row.obligationBasisCoverage,
            'batchLotNo': row.batchLotNo,
            'requiredByDate': row.requiredByDate,
            'contractorStatus': row.contractorStatus,
            'engineerStatus': row.engineerStatus,
          },
        )
        .toList(),
  };
}

QualityTestRegisterSnapshot decodeQualitySnapshot(Map<String, dynamic> json) {
  return QualityTestRegisterSnapshot(
    total: _int(json['total']) ?? 0,
    projects: _qualityOptions(json['projects']),
    sections: _qualityOptions(json['sections']),
    contracts: _qualityOptions(json['contracts']),
    materials: _qualityOptions(json['materials']),
    rows: _list(json['rows'])
        .map(
          (Map<String, dynamic> row) => QualityTestObligationRow(
            id: _int(row['id']) ?? 0,
            obligationCode: _text(row['obligationCode']),
            projectId: _text(row['projectId']),
            projectName: _text(row['projectName']),
            sectionName: _text(row['sectionName']),
            contractId: _text(row['contractId']),
            contractName: _text(row['contractName']),
            materialCode: _text(row['materialCode']),
            materialName: _text(row['materialName']),
            testName: _text(row['testName']),
            frequencyBasis: _text(row['frequencyBasis']),
            generatedFrom: _text(row['generatedFrom']),
            obligationBasisCoverage: _text(row['obligationBasisCoverage']),
            batchLotNo: _text(row['batchLotNo']),
            requiredByDate: _text(row['requiredByDate']),
            contractorStatus: _text(row['contractorStatus']),
            engineerStatus: _text(row['engineerStatus']),
          ),
        )
        .toList(growable: false),
  );
}

Map<String, dynamic> _option(RfiFilterOption option) {
  return <String, dynamic>{
    'id': option.id,
    'label': option.label,
    'numberId': option.numberId,
  };
}

Map<String, dynamic> _inspectionRow(RfiInspectionRow row) {
  return <String, dynamic>{
    'id': row.id,
    'rfiId': row.rfiId,
    'rfiCategory': row.rfiCategory,
    'projectName': row.projectName,
    'contractName': row.contractName,
    'contractId': row.contractId,
    'structure': row.structure,
    'structureType': row.structureType,
    'element': row.element,
    'description': row.description,
    'contractor': row.contractor,
    'assignedPersonClient': row.assignedPersonClient,
    'dateOfSubmission': row.dateOfSubmission,
    'dateOfInspection': row.dateOfInspection,
    'timeOfInspection': row.timeOfInspection,
    'contractorSubmittedOn': row.contractorSubmittedOn,
    'measurementType': row.measurementType,
    'totalQty': row.totalQty,
    'status': row.status,
    'inspectionStatus': row.inspectionStatus,
    'action': row.action,
  };
}

Map<String, dynamic> _qualityOption(QualityTestOption option) {
  return <String, dynamic>{'value': option.value, 'label': option.label};
}

List<RfiFilterOption> _options(Object? raw) {
  return _list(raw)
      .map(
        (Map<String, dynamic> row) => RfiFilterOption(
          id: _text(row['id']),
          label: _text(row['label']),
          numberId: _int(row['numberId']),
        ),
      )
      .toList(growable: false);
}

List<QualityTestOption> _qualityOptions(Object? raw) {
  return _list(raw)
      .map(
        (Map<String, dynamic> row) => QualityTestOption(
          value: _text(row['value']),
          label: _text(row['label']),
        ),
      )
      .toList(growable: false);
}

List<Map<String, dynamic>> _list(Object? raw) {
  if (raw is! List) {
    return const <Map<String, dynamic>>[];
  }
  return raw
      .whereType<Map>()
      .map((Map<dynamic, dynamic> item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

String _text(Object? value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}

String? _nullable(Object? value) {
  if (value == null) {
    return null;
  }
  final String text = value.toString();
  return text.isEmpty ? null : text;
}

int? _int(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}

double? _double(Object? value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}

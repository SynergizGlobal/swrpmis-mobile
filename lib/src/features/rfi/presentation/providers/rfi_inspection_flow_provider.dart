import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_reads.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/offline_inspection_draft.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_inspection_flow_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_checklist_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_details.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_stored_file.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_uploaded_by.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_user_role.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/rfi_inspection_errors.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/work_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_final_submit_payload.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/rfi_inspection_pdf.dart';
import 'package:flutter/services.dart';

class RfiInspectionFlowArgs {
  const RfiInspectionFlowArgs({
    required this.rfiId,
    required this.rfiCategory,
    required this.offline,
    this.viewOnly = false,
  });

  final int rfiId;
  final String rfiCategory;
  final bool offline;

  /// Read-only Step 2 opened from "View Details" (no draft/submit/uploads).
  final bool viewOnly;

  String get inspectionMode => offline ? 'OFFLINE' : 'ONLINE';

  @override
  bool operator ==(Object other) {
    return other is RfiInspectionFlowArgs &&
        other.rfiId == rfiId &&
        other.rfiCategory == rfiCategory &&
        other.offline == offline &&
        other.viewOnly == viewOnly;
  }

  @override
  int get hashCode => Object.hash(rfiId, rfiCategory, offline, viewOnly);
}

class RfiInspectionMeasurementRow {
  const RfiInspectionMeasurementRow({
    this.activityName = '',
    this.component = '',
    this.element = '',
    this.description = '',
    this.activityIdFk,
    this.type = 'Select',
    this.units = 'Select U',
    this.length = '',
    this.breadth = '',
    this.height = '',
    this.weight = '',
    this.no = '',
    this.totalQty = 0,
  });

  final String activityName;

  /// Shown in the table only, like the web; not edited or re-sent.
  final String component;
  final String element;

  /// Per-row measurement description from create / rfi-details.
  final String description;

  /// The P6 activity this row measures; sent back as `activityIdFk`.
  final int? activityIdFk;
  final String type;
  final String units;
  final String length;
  final String breadth;
  final String height;
  final String weight;
  final String no;
  final double totalQty;

  RfiInspectionMeasurementRow copyWith({
    String? activityName,
    String? description,
    String? type,
    String? units,
    String? length,
    String? breadth,
    String? height,
    String? weight,
    String? no,
    double? totalQty,
  }) {
    return RfiInspectionMeasurementRow(
      activityName: activityName ?? this.activityName,
      component: component,
      element: element,
      description: description ?? this.description,
      activityIdFk: activityIdFk,
      type: type ?? this.type,
      units: units ?? this.units,
      length: length ?? this.length,
      breadth: breadth ?? this.breadth,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      no: no ?? this.no,
      totalQty: totalQty ?? this.totalQty,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'activityName': activityName,
      'description': description.trim().isEmpty ? null : description.trim(),
      'measurementType': type == 'Select' ? null : type,
      'units': units == 'Select U' ? null : units,
      'length': double.tryParse(length),
      'breadth': double.tryParse(breadth),
      'height': double.tryParse(height),
      'weight': double.tryParse(weight),
      'noOfItems': int.tryParse(no),
      'totalQty': totalQty,
    };
  }
}

class RfiLocalSupportingDoc {
  const RfiLocalSupportingDoc({
    required this.path,
    this.description = '',
    this.onServer = false,
  });

  /// Phone file path for a newly picked PDF, or the server path of one that
  /// was already uploaded.
  final String path;
  final String description;

  /// True for documents loaded from the RFI; only new phone files are sent
  /// again with Submit.
  final bool onServer;

  bool get isNewUpload => !onServer && !path.startsWith('http');

  RfiLocalSupportingDoc copyWith({String? description}) {
    return RfiLocalSupportingDoc(
      path: path,
      description: description ?? this.description,
      onServer: onServer,
    );
  }
}

/// The new PDFs Submit uploads as `supportingFiles`, each with its typed
/// description, in the same order.
List<RfiLocalSupportingDoc> rfiSupportingUploads(
  List<RfiLocalSupportingDoc> docs,
) {
  return docs
      .where((RfiLocalSupportingDoc d) => d.isNewUpload && d.path.isNotEmpty)
      .toList(growable: false);
}

class RfiInspectionFlowState {
  const RfiInspectionFlowState({
    required this.args,
    this.details,
    this.currentStep = 1,
    this.loading = true,
    this.busy = false,
    this.error,
    this.selfiePath,
    this.chainage = '',
    this.location = '',
    this.dateOfInspection = '',
    this.timeOfInspection = '',
    this.contractorRepresentative = '',
    this.contractorDescription = '',
    this.fddTestPitNos = '',
    this.fieldCompactionPercentage = '',
    this.manpowerDeployment = '',
    this.mpDeploymentDetails = '',
    this.testInSiteLab = 'Visual',
    this.testReportPath,
    this.conInspectionId,
    this.measurements = const <RfiInspectionMeasurementRow>[
      RfiInspectionMeasurementRow(),
    ],
    this.supportingDocuments = const <RfiLocalSupportingDoc>[],
    this.locationPermissionDenied = false,
    this.locationLoading = false,
    this.engineerStatus = '',
    this.engineerRemarks = '',
    this.localSiteImages = const <String>[],
    this.checklistComplete = false,
    this.checklistChecking = false,
    this.checklistIncompleteEnclosure,
    this.checklistIncompleteMessage,
  });

  final RfiInspectionFlowArgs args;
  final RfiInspectionDetails? details;
  final int currentStep;
  final bool loading;
  final bool busy;
  final Object? error;
  final String? selfiePath;
  final String chainage;
  final String location;
  final String dateOfInspection;
  final String timeOfInspection;
  final String contractorRepresentative;
  final String contractorDescription;
  final String fddTestPitNos;
  final String fieldCompactionPercentage;
  final String manpowerDeployment;
  final String mpDeploymentDetails;
  final String testInSiteLab;
  final String? testReportPath;
  final int? conInspectionId;
  final List<RfiInspectionMeasurementRow> measurements;
  final List<RfiLocalSupportingDoc> supportingDocuments;
  final bool locationPermissionDenied;
  final bool locationLoading;

  /// Engineer's decision: Accepted, Rejected or Returned_For_Rectification.
  final String engineerStatus;

  /// "Remarks By Client"; required for Reject / Return only (hidden on Accepted).
  final String engineerRemarks;

  /// Site photos copied into app documents for a local draft.
  final List<String> localSiteImages;

  /// Local Step 2 gate: every enclosure satisfies upload OR role checklist.
  /// Starts false (fail closed) until [RfiInspectionFlowController.refreshChecklistCompleteness].
  final bool checklistComplete;

  /// True while enclosure completeness is being fetched.
  final bool checklistChecking;

  /// Enclosure name that still fails the Step 2 enclosure rule, if any.
  final String? checklistIncompleteEnclosure;

  /// User-facing reason for [checklistIncompleteEnclosure] (upload vs checklist).
  final String? checklistIncompleteMessage;

  bool get hasSelfie => selfiePath != null && selfiePath!.trim().isNotEmpty;

  bool get canGoNext => hasSelfie && !busy && !loading;

  RfiInspectionFlowState copyWith({
    RfiInspectionDetails? details,
    int? currentStep,
    bool? loading,
    bool? busy,
    Object? error = _keep,
    bool clearError = false,
    String? selfiePath = _keepString,
    bool clearSelfie = false,
    String? chainage,
    String? location,
    String? dateOfInspection,
    String? timeOfInspection,
    String? contractorRepresentative,
    String? contractorDescription,
    String? fddTestPitNos,
    String? fieldCompactionPercentage,
    String? manpowerDeployment,
    String? mpDeploymentDetails,
    String? testInSiteLab,
    String? testReportPath = _keepString,
    bool clearTestReport = false,
    int? conInspectionId = _keepInt,
    List<RfiInspectionMeasurementRow>? measurements,
    List<RfiLocalSupportingDoc>? supportingDocuments,
    bool? locationPermissionDenied,
    bool? locationLoading,
    String? engineerStatus,
    String? engineerRemarks,
    List<String>? localSiteImages,
    bool? checklistComplete,
    bool? checklistChecking,
    Object? checklistIncompleteEnclosure = _keep,
    Object? checklistIncompleteMessage = _keep,
  }) {
    return RfiInspectionFlowState(
      args: args,
      details: details ?? this.details,
      currentStep: currentStep ?? this.currentStep,
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      error: clearError ? null : (identical(error, _keep) ? this.error : error),
      selfiePath: clearSelfie
          ? null
          : (identical(selfiePath, _keepString) ? this.selfiePath : selfiePath),
      chainage: chainage ?? this.chainage,
      location: location ?? this.location,
      dateOfInspection: dateOfInspection ?? this.dateOfInspection,
      timeOfInspection: timeOfInspection ?? this.timeOfInspection,
      contractorRepresentative:
          contractorRepresentative ?? this.contractorRepresentative,
      contractorDescription:
          contractorDescription ?? this.contractorDescription,
      fddTestPitNos: fddTestPitNos ?? this.fddTestPitNos,
      fieldCompactionPercentage:
          fieldCompactionPercentage ?? this.fieldCompactionPercentage,
      manpowerDeployment: manpowerDeployment ?? this.manpowerDeployment,
      mpDeploymentDetails: mpDeploymentDetails ?? this.mpDeploymentDetails,
      testInSiteLab: testInSiteLab ?? this.testInSiteLab,
      testReportPath: clearTestReport
          ? null
          : (identical(testReportPath, _keepString)
                ? this.testReportPath
                : testReportPath),
      conInspectionId: identical(conInspectionId, _keepInt)
          ? this.conInspectionId
          : conInspectionId,
      measurements: measurements ?? this.measurements,
      supportingDocuments: supportingDocuments ?? this.supportingDocuments,
      locationPermissionDenied:
          locationPermissionDenied ?? this.locationPermissionDenied,
      locationLoading: locationLoading ?? this.locationLoading,
      engineerStatus: engineerStatus ?? this.engineerStatus,
      engineerRemarks: engineerRemarks ?? this.engineerRemarks,
      localSiteImages: localSiteImages ?? this.localSiteImages,
      checklistComplete: checklistComplete ?? this.checklistComplete,
      checklistChecking: checklistChecking ?? this.checklistChecking,
      checklistIncompleteEnclosure:
          identical(checklistIncompleteEnclosure, _keep)
          ? this.checklistIncompleteEnclosure
          : checklistIncompleteEnclosure as String?,
      checklistIncompleteMessage: identical(checklistIncompleteMessage, _keep)
          ? this.checklistIncompleteMessage
          : checklistIncompleteMessage as String?,
    );
  }
}

const Object _keep = Object();
const String _keepString = '__keep__';
const int _keepInt = -999999001;

final rfiInspectionFlowControllerProvider = NotifierProvider.autoDispose
    .family<
      RfiInspectionFlowController,
      RfiInspectionFlowState,
      RfiInspectionFlowArgs
    >(RfiInspectionFlowController.new);

class RfiInspectionFlowController
    extends
        AutoDisposeFamilyNotifier<
          RfiInspectionFlowState,
          RfiInspectionFlowArgs
        > {
  @override
  RfiInspectionFlowState build(RfiInspectionFlowArgs arg) {
    Future<void>.microtask(load);
    return RfiInspectionFlowState(args: arg);
  }

  RfiInspectionFlowRemoteDataSource get _source =>
      ref.read(rfiInspectionFlowRemoteDataSourceProvider);

  /// `/inspection-access` answer, used when the user type is not one the
  /// app recognises.
  String _accessType = '';

  /// Drops stale checklist completeness results when a newer refresh starts.
  int _checklistRefreshToken = 0;

  RfiUserRole get role {
    final AuthSession? session = ref.read(authControllerProvider).valueOrNull;
    return rfiInspectionRole(
      RfiUserRoleResolver.fromSession(session),
      _accessType,
    );
  }

  String get uploadedBy => rfiInspectionUploadedBy(role);

  String get checklistUploadedBy => rfiChecklistUploadedBy(role);

  Future<void> load() async {
    if (_accessType.isEmpty) {
      final String category = arg.rfiCategory.isEmpty ? 'WORK' : arg.rfiCategory;
      try {
        if (ref.read(offlineModeProvider)) {
          _accessType =
              (await OfflineReads.inspectionAccess(ref.read, category))
                  .accessType;
        } else {
          _accessType = (await _source.fetchAccess(category)).accessType;
        }
      } on Object {
        _accessType = '';
      }
    }
    state = state.copyWith(loading: true, clearError: true);
    try {
      final RfiInspectionDetails details = ref.read(offlineModeProvider)
          ? await OfflineReads.inspectionDetails(ref.read, arg.rfiId)
          : await _source.fetchDetails(arg.rfiId);
      final RfiInspectionDetailRfi rfi = details.rfi;
      final List<RfiInspectionMeasurementRow> rows =
          details.measurements.isEmpty
          ? <RfiInspectionMeasurementRow>[const RfiInspectionMeasurementRow()]
          : details.measurements
                .map(
                  (RfiInspectionMeasurement m) => RfiInspectionMeasurementRow(
                    activityName: m.activityName,
                    component: m.component,
                    element: m.element,
                    description: m.description,
                    activityIdFk: m.activityIdFk,
                    type: m.measurementType.isEmpty
                        ? 'Select'
                        : m.measurementType,
                    units: m.units.isEmpty ? 'Select U' : m.units,
                    length: m.length,
                    breadth: m.breadth,
                    height: m.height,
                    weight: m.weight,
                    no: m.noOfItems,
                    totalQty: m.totalQty,
                  ),
                )
                .toList();
      final bool engineer = isEngineer;
      final List<RfiSupportingDocument> serverDocs = engineer
          ? (rfi.enggSupDocs.isNotEmpty ? rfi.enggSupDocs : rfi.conSupDocs)
          : rfi.conSupDocs;
      final List<RfiLocalSupportingDoc> docs = serverDocs
          .map(
            (RfiSupportingDocument d) => RfiLocalSupportingDoc(
              path: d.path,
              description: d.description,
              onServer: true,
            ),
          )
          .toList();
      final String descriptionFromServer = engineer
          ? _firstNonEmpty(<String>[
              rfi.field('enggDescriptionEnclosure'),
              rfi.field('descriptionEnclosure'),
              rfi.field('conDescriptionEnclosure'),
            ])
          : _firstNonEmpty(<String>[
              rfi.field('conDescriptionEnclosure'),
              rfi.field('descriptionEnclosure'),
            ]);
      final String statusFromServer = rfiNormalizeEngineerStatus(
        rfiEngineerDecisionRaw(rfi),
      );
      final String remarksFromServer = rfiClientRemarksFromRfi(rfi);
      state = state.copyWith(
        details: details,
        loading: false,
        currentStep: arg.viewOnly ? 2 : state.currentStep,
        chainage: state.chainage.isEmpty ? rfi.chainage : state.chainage,
        location: state.location.isEmpty ? rfi.location : state.location,
        dateOfInspection: rfi.dateOfInspection.isEmpty
            ? state.dateOfInspection
            : rfi.dateOfInspection,
        timeOfInspection: rfi.timeOfInspection.isEmpty
            ? state.timeOfInspection
            : rfi.timeOfInspection,
        contractorRepresentative: state.contractorRepresentative.isEmpty
            ? rfi.nameOfRepresentative
            : state.contractorRepresentative,
        contractorDescription: state.contractorDescription.isEmpty
            ? descriptionFromServer
            : state.contractorDescription,
        fddTestPitNos: state.fddTestPitNos.isEmpty
            ? rfi.field('fddTestPitNos')
            : state.fddTestPitNos,
        fieldCompactionPercentage: state.fieldCompactionPercentage.isEmpty
            ? rfi.field('fieldCompactionPercentage')
            : state.fieldCompactionPercentage,
        manpowerDeployment: state.manpowerDeployment.isEmpty
            ? rfi.field('manpowerDeployment')
            : state.manpowerDeployment,
        mpDeploymentDetails: state.mpDeploymentDetails.isEmpty
            ? rfi.field('mpDeploymentDetails')
            : state.mpDeploymentDetails,
        testInSiteLab: rfi.testInSiteOrLab.isEmpty
            ? state.testInSiteLab
            : _displayTestType(rfi.testInSiteOrLab),
        conInspectionId: rfi.conInspectionId ?? state.conInspectionId,
        measurements: rows,
        supportingDocuments: state.supportingDocuments.isEmpty
            ? docs
            : state.supportingDocuments,
        engineerStatus: state.engineerStatus.isEmpty
            ? statusFromServer
            : state.engineerStatus,
        engineerRemarks: state.engineerRemarks.isEmpty
            ? remarksFromServer
            : state.engineerRemarks,
      );
      if (state.currentStep == 2) {
        Future<void>.microtask(refreshChecklistCompleteness);
      }
      await _applyLocalDraft();
    } on Object catch (error) {
      state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> refreshDetails() => load();

  void setStep(int step) {
    if (arg.viewOnly) {
      return;
    }
    state = state.copyWith(currentStep: step);
    if (step == 2) {
      if (state.location.trim().isEmpty) {
        fetchLocation();
      }
      Future<void>.microtask(refreshChecklistCompleteness);
    }
  }

  void updateChainage(String value) => state = state.copyWith(chainage: value);

  void updateLocation(String value) => state = state.copyWith(location: value);

  void updateContractorRepresentative(String value) =>
      state = state.copyWith(contractorRepresentative: value);

  void updateFddTestPitNos(String value) =>
      state = state.copyWith(fddTestPitNos: value);

  void updateFieldCompactionPercentage(String value) =>
      state = state.copyWith(fieldCompactionPercentage: value);

  void updateManpowerDeployment(String value) =>
      state = state.copyWith(manpowerDeployment: value);

  void updateMpDeploymentDetails(String value) =>
      state = state.copyWith(mpDeploymentDetails: value);

  bool get showsEarthworkInspectionFields {
    final RfiInspectionDetailRfi? rfi = state.details?.rfi;
    if (rfi == null) {
      return false;
    }
    return rfiShowsEarthworkInspectionFields(
      structureType: rfi.structureType,
      isRfiRequired: rfi.field('isRfiRequired'),
    );
  }

  /// True for the client/engineer side; the web's `inspectionAccessType`
  /// is ENGINEER for every non-contractor role.
  bool get isEngineer => !rfiRoleIsContractorSide(role);

  /// `uploadedBy` for submit and PDF upload: CON or ENGG (web values).
  String get submitUploadedBy => isEngineer ? 'ENGG' : 'CON';

  /// Server path for a CON-uploaded Lab/Site test report (`rfi.testReport`).
  ///
  /// ENGG finalSubmit keeps this on the server and does not re-upload the file.
  String get serverTestReportPath {
    final RfiInspectionDetailRfi? rfi = state.details?.rfi;
    if (rfi == null) {
      return '';
    }
    return rfiFirstNonEmpty(<String>[
      rfi.field('testReport'),
      rfi.field('testSiteDocumentsContractor'),
    ]);
  }

  /// Local pick or an already-uploaded server report (web ENGG path).
  bool get hasTestReportForSubmit => rfiInspectionHasTestReport(
    testInSiteLab: state.testInSiteLab,
    localTestReportPath: state.testReportPath,
    serverTestReportPath: serverTestReportPath,
  );

  bool get isRfiNotRequired =>
      !rfiRequiresStamp(state.details?.rfi.field('isRfiRequired') ?? '');

  bool get isReturningForRectification =>
      isEngineer && state.engineerStatus == rfiReturnForRectification;

  /// Contractor re-inspecting after the engineer returned the RFI.
  ///
  /// Matches the engineer decision (`Returned_For_Rectification`) or the
  /// workflow status (`UNDER_CON_RECTIFICATION`) from rfi-details.
  bool get isContractorAfterReturn {
    if (isEngineer) {
      return false;
    }
    if (state.engineerStatus == rfiReturnForRectification) {
      return true;
    }
    final String workflow = (state.details?.rfi.field('status') ?? '')
        .trim()
        .toUpperCase()
        .replaceAll(' ', '_');
    return workflow == 'UNDER_CON_RECTIFICATION';
  }

  void updateEngineerStatus(String value) =>
      state = state.copyWith(engineerStatus: value);

  void updateEngineerRemarks(String value) => state = state.copyWith(
    engineerRemarks: value.length > 1000 ? value.substring(0, 1000) : value,
  );

  /// GETs every enclosure checklist and updates [RfiInspectionFlowState.checklistComplete].
  ///
  /// Per enclosure: uploaded PDF/file satisfies; else non-empty checklist must
  /// be complete for the role; empty checklist with no upload fails.
  /// Fail closed: load errors leave Submit disabled.
  Future<void> refreshChecklistCompleteness() async {
    final int token = ++_checklistRefreshToken;
    final RfiInspectionDetails? details = state.details;
    if (details == null) {
      if (token != _checklistRefreshToken) {
        return;
      }
      state = state.copyWith(
        checklistChecking: false,
        checklistComplete: false,
        checklistIncompleteEnclosure: null,
        checklistIncompleteMessage: null,
      );
      return;
    }
    if (details.enclosures.isEmpty) {
      if (token != _checklistRefreshToken) {
        return;
      }
      state = state.copyWith(
        checklistChecking: false,
        checklistComplete: true,
        checklistIncompleteEnclosure: null,
        checklistIncompleteMessage: null,
      );
      return;
    }

    state = state.copyWith(checklistChecking: true);
    final bool contractor = rfiRoleIsContractorSide(role);
    String? incomplete;
    String? incompleteMessage;

    for (final RfiInspectionEnclosure e in details.enclosures) {
      if (e.hasUploadedFile) {
        continue;
      }
      try {
        final List<RfiChecklistItem> items = await loadChecklist(e);
        final RfiEnclosureStep2Gap? gap = rfiEnclosureStep2Gap(
          hasUpload: false,
          items: items,
          contractorSide: contractor,
        );
        if (gap != null) {
          incomplete = e.enclosureName;
          incompleteMessage = rfiEnclosureStep2IncompleteMessage(
            enclosureName: e.enclosureName,
            gap: gap,
          );
          break;
        }
      } on Object {
        incomplete = e.enclosureName;
        incompleteMessage = rfiEnclosureStep2IncompleteMessage(
          enclosureName: e.enclosureName,
          gap: RfiEnclosureStep2Gap.needsChecklist,
        );
        break;
      }
    }

    if (token != _checklistRefreshToken) {
      return;
    }
    state = state.copyWith(
      checklistChecking: false,
      checklistComplete: incomplete == null,
      checklistIncompleteEnclosure: incomplete,
      checklistIncompleteMessage: incompleteMessage,
    );
  }

  /// Returns a user-facing incomplete reason, or null when every enclosure
  /// satisfies upload OR role checklist.
  ///
  /// Re-GETs via [refreshChecklistCompleteness] as a Submit-tap safety net.
  Future<String?> checklistIncomplete() async {
    await refreshChecklistCompleteness();
    if (state.checklistComplete) {
      return null;
    }
    final String? message = state.checklistIncompleteMessage;
    if (message != null && message.isNotEmpty) {
      return message;
    }
    final String? enclosure = state.checklistIncompleteEnclosure;
    final String name = (enclosure == null || enclosure.isEmpty)
        ? 'enclosure'
        : enclosure;
    return rfiEnclosureStep2IncompleteMessage(
      enclosureName: name,
      gap: RfiEnclosureStep2Gap.needsChecklist,
    );
  }

  /// Web rule: a checklist row the contractor marked YES and the engineer
  /// marked NO forces the inspection to Rejected.
  Future<bool> checklistConflict() async {
    final RfiInspectionDetails? details = state.details;
    if (details == null) {
      return false;
    }
    for (final RfiInspectionEnclosure e in details.enclosures) {
      try {
        final List<RfiChecklistItem> items = await loadChecklist(e);
        if (items.any(
          (RfiChecklistItem i) =>
              i.contractorStatus.toUpperCase() == 'YES' &&
              i.engineerStatus.toUpperCase() == 'NO',
        )) {
          return true;
        }
      } on Object {
        // An unreadable checklist cannot prove a conflict.
      }
    }
    return false;
  }

  void updateContractorDescription(String value) =>
      state = state.copyWith(contractorDescription: value);

  void updateSelfie(String? path) {
    if (path == null || path.trim().isEmpty) {
      state = state.copyWith(clearSelfie: true);
      return;
    }
    state = state.copyWith(selfiePath: path.trim());
  }

  void updateTestInSiteLab(String value) {
    state = state.copyWith(
      testInSiteLab: value,
      clearTestReport: !rfiInspectionRequiresTestReport(value),
    );
  }

  void updateTestReport(String? path) {
    if (path == null || path.trim().isEmpty) {
      state = state.copyWith(clearTestReport: true);
      return;
    }
    state = state.copyWith(testReportPath: path.trim());
  }

  void updateMeasurement(int index, RfiInspectionMeasurementRow row) {
    final List<RfiInspectionMeasurementRow> list =
        List<RfiInspectionMeasurementRow>.from(state.measurements);
    if (index < 0 || index >= list.length) {
      return;
    }
    RfiInspectionMeasurementRow updated = row;
    if (list[index].type != row.type) {
      updated = row.copyWith(
        units: _defaultUnit(row.type),
        length: '',
        breadth: '',
        height: '',
        weight: '',
        no: '',
      );
    }
    // Percent: Total Qty is typed (as on the web), not calculated.
    final bool typedTotal = workRfiFieldsFor(updated.type).totalQty;
    list[index] = typedTotal
        ? updated.copyWith(
            totalQty: list[index].type == updated.type ? updated.totalQty : 0,
          )
        : updated.copyWith(totalQty: _computeQty(updated));
    state = state.copyWith(measurements: list);
  }

  void addMeasurementRow() {
    state = state.copyWith(
      measurements: <RfiInspectionMeasurementRow>[
        ...state.measurements,
        const RfiInspectionMeasurementRow(),
      ],
    );
  }

  void addSupportingDoc(String path) {
    state = state.copyWith(
      supportingDocuments: <RfiLocalSupportingDoc>[
        ...state.supportingDocuments,
        RfiLocalSupportingDoc(path: path),
      ],
    );
  }

  void updateSupportingDocDescription(int index, String description) {
    final List<RfiLocalSupportingDoc> list = List<RfiLocalSupportingDoc>.from(
      state.supportingDocuments,
    );
    if (index < 0 || index >= list.length) {
      return;
    }
    list[index] = list[index].copyWith(description: description);
    state = state.copyWith(supportingDocuments: list);
  }

  void removeSupportingDoc(int index) {
    final List<RfiLocalSupportingDoc> list = List<RfiLocalSupportingDoc>.from(
      state.supportingDocuments,
    );
    if (index < 0 || index >= list.length) {
      return;
    }
    list.removeAt(index);
    state = state.copyWith(supportingDocuments: list);
  }

  Future<void> fetchLocation() async {
    state = state.copyWith(
      locationLoading: true,
      locationPermissionDenied: false,
      clearError: true,
    );
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          locationLoading: false,
          error: 'Location services are disabled.',
        );
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          locationLoading: false,
          locationPermissionDenied: true,
        );
        return;
      }
      final Position position = await Geolocator.getCurrentPosition();
      final List<Placemark> marks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (marks.isEmpty) {
        state = state.copyWith(
          locationLoading: false,
          location:
              '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}',
        );
        return;
      }
      final Placemark p = marks.first;
      final String address =
          <String?>[
                p.name,
                p.subLocality,
                p.locality,
                p.subAdministrativeArea,
                p.administrativeArea,
                p.postalCode,
                p.country,
              ]
              .whereType<String>()
              .where((String part) => part.trim().isNotEmpty)
              .join(', ');
      state = state.copyWith(location: address, locationLoading: false);
    } on Object catch (error) {
      state = state.copyWith(
        locationLoading: false,
        error: rfiInspectionErrorMessage(error),
      );
    }
  }

  /// Step 1 -> Step 2 is local only, like the web: the selfie stays on the
  /// device and reaches the server with Save as Draft or Submit.
  void continueToStep2() {
    if (!state.hasSelfie) {
      throw StateError('Selfie is required.');
    }
    setStep(2);
  }

  Future<void> saveAsDraft() async {
    if (!state.hasSelfie) {
      throw StateError('Selfie is required to save draft.');
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      if (await _useLocalDraft()) {
        final List<String> images = await _saveLocal();
        state = state.copyWith(busy: false, localSiteImages: images);
        return;
      }
      final int id = await _source.saveDraft(
        data: _draftPayload(),
        selfiePath: state.selfiePath!,
      );
      state = state.copyWith(busy: false, conInspectionId: id);
      await refreshDetails();
    } on Object catch (error) {
      state = state.copyWith(busy: false, error: error);
      rethrow;
    }
  }

  Future<String> submit() async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final String message = await _source.finalSubmit(
        data: _submitPayload(),
        selfiePath: state.selfiePath,
        supportingFiles: rfiSupportingUploads(state.supportingDocuments)
            .map(
              (RfiLocalSupportingDoc d) =>
                  (path: d.path, description: d.description),
            )
            .toList(growable: false),
        testReportPath: state.testReportPath,
      );
      state = state.copyWith(busy: false);
      return message;
    } on Object catch (error) {
      final bool draftSaved = await _saveDraftAfterFailedSubmit();
      state = state.copyWith(busy: false, error: error);
      throw RfiSubmitFailure(error, draftSaved: draftSaved);
    }
  }

  /// Full contractor submit, in the web's order:
  /// session → generate PDF → upload PDF → e-sign/stamp → final submit.
  /// [onStep] reports each step's progress for the progress sheet. Stamping
  /// is skipped when RFI Required is "No". Returns the server's message.
  Future<String> submitWithSteps(
    void Function(RfiSubmitStep step, RfiStepStatus status) onStep,
  ) async {
    state = state.copyWith(busy: true, clearError: true);
    final bool rectification = isReturningForRectification;
    RfiSubmitStep current = rectification
        ? RfiSubmitStep.rectifyPrepare
        : RfiSubmitStep.session;
    Future<String> finalSubmit() => _source.finalSubmit(
      data: _submitPayload(),
      selfiePath: state.selfiePath,
      supportingFiles: rfiSupportingUploads(state.supportingDocuments)
          .map(
            (RfiLocalSupportingDoc d) =>
                (path: d.path, description: d.description),
          )
          .toList(growable: false),
      testReportPath: state.testReportPath,
    );
    try {
      // Engineer returning for rectification: session-check then finalSubmit
      // only (no PDF, upload or stamping) — same as the web.
      if (rectification) {
        onStep(current, RfiStepStatus.active);
        await _source.checkSession();
        onStep(current, RfiStepStatus.done);
        current = RfiSubmitStep.rectifySend;
        onStep(current, RfiStepStatus.active);
        final String message = await finalSubmit();
        onStep(current, RfiStepStatus.done);
        state = state.copyWith(busy: false);
        return message;
      }

      onStep(current, RfiStepStatus.active);
      await _source.checkSession();
      onStep(current, RfiStepStatus.done);

      current = RfiSubmitStep.pdf;
      onStep(current, RfiStepStatus.active);
      final Uint8List pdf = await _buildInspectionPdf();
      onStep(current, RfiStepStatus.done);

      current = RfiSubmitStep.upload;
      onStep(current, RfiStepStatus.active);
      if (isEngineer) {
        await _source.uploadEngineerPdf(
          rfiId: arg.rfiId,
          pdf: pdf,
          inspectionStatus: state.engineerStatus,
          engineerRemarks: state.engineerRemarks,
        );
      } else {
        await _source.uploadContractorPdf(rfiId: arg.rfiId, pdf: pdf);
      }
      onStep(current, RfiStepStatus.done);

      current = RfiSubmitStep.stamp;
      if (isRfiNotRequired) {
        onStep(current, RfiStepStatus.skipped);
      } else {
        onStep(current, RfiStepStatus.active);
        if (isEngineer) {
          await _source.stampEngineerPdf(rfiId: arg.rfiId);
        } else {
          await _source.stampContractorPdf(
            rfiId: arg.rfiId,
            txnId: rfiStampTxnId(),
          );
        }
        onStep(current, RfiStepStatus.done);
      }

      current = RfiSubmitStep.finalize;
      onStep(current, RfiStepStatus.active);
      final String message = await finalSubmit();
      onStep(current, RfiStepStatus.done);
      state = state.copyWith(busy: false);
      return message;
    } on Object catch (error) {
      onStep(current, RfiStepStatus.failed);
      // Only a failed final submit falls back to a draft; earlier steps
      // changed nothing the inspector would lose.
      final bool draftSaved =
          current == RfiSubmitStep.finalize &&
          await _saveDraftAfterFailedSubmit();
      state = state.copyWith(busy: false, error: error);
      throw RfiSubmitStepFailure(current, error, draftSaved: draftSaved);
    }
  }

  /// Collects everything the web's `pdfPayload` holds and builds the merged
  /// inspection PDF.
  Future<Uint8List> _buildInspectionPdf() async {
    final RfiInspectionDetails details = state.details!;
    final RfiInspectionDetailRfi rfi = details.rfi;

    Future<Uint8List?> stored(String path) async {
      if (path.trim().isEmpty) {
        return null;
      }
      try {
        return await _source.previewStoredFile(path.trim());
      } on Object {
        return null;
      }
    }

    Future<List<Uint8List>> all(Iterable<Future<Uint8List?>> files) async =>
        (await Future.wait(files)).whereType<Uint8List>().toList();

    // Checklists for every enclosure, as at submit time on the web.
    final List<RfiInspectionEnclosure> unique = <RfiInspectionEnclosure>[];
    for (final RfiInspectionEnclosure e in details.enclosures) {
      if (!unique.any(
        (RfiInspectionEnclosure u) =>
            u.enclosureName == e.enclosureName &&
            u.rfiDescription == e.rfiDescription,
      )) {
        unique.add(e);
      }
    }
    final List<RfiPdfEnclosure> enclosures = await Future.wait(
      unique.map((RfiInspectionEnclosure e) async {
        List<RfiChecklistItem> items = const <RfiChecklistItem>[];
        try {
          items = await loadChecklist(e);
        } on Object {
          items = const <RfiChecklistItem>[];
        }
        return RfiPdfEnclosure(
          rfiDescription: e.rfiDescription,
          enclosure: e.enclosureName,
          checklist: items
              .map(
                (RfiChecklistItem i) => RfiPdfChecklistRow(
                  description: i.checklistDescription,
                  contractorStatus: i.contractorStatus,
                  engineerStatus: i.engineerStatus,
                  contractorRemark: i.contractorRemarks,
                  engineerRemark: i.engineerRemark,
                ),
              )
              .toList(),
        );
      }),
    );

    final Set<String> enclosurePaths = <String>{
      for (final RfiInspectionEnclosure e in details.enclosures)
        if (e.enclosureUploadedFile.trim().isNotEmpty)
          e.enclosureUploadedFile.trim(),
    };
    final List<Uint8List> enclosurePdfs = await all(enclosurePaths.map(stored));

    // Skip video paths — PDF only embeds images (same as looksLikeImage filter).
    final List<Uint8List> conImages = await all(
      rfi.conSiteImgs
          .where((String p) => !RfiStoredFile.looksLikeVideoPath(p))
          .map(stored),
    );
    final List<Uint8List> enggImages = await all(
      rfi.enggSiteImgs
          .where((String p) => !RfiStoredFile.looksLikeVideoPath(p))
          .map(stored),
    );

    final List<Uint8List> supporting = await all(<Future<Uint8List?>>[
      for (final RfiLocalSupportingDoc d in state.supportingDocuments)
        d.onServer
            ? stored(d.path)
            : File(d.path).readAsBytes().then<Uint8List?>(
                (Uint8List b) => b,
                onError: (Object _) => null,
              ),
      for (final RfiSupportingDocument d in rfi.enggSupDocs) stored(d.path),
    ]);

    final String? localReport = state.testReportPath;
    final List<Uint8List> testReports = await all(<Future<Uint8List?>>[
      if (localReport != null && localReport.isNotEmpty)
        File(localReport).readAsBytes().then<Uint8List?>(
          (Uint8List b) => b,
          onError: (Object _) => null,
        )
      else
        stored(rfi.field('testReport')),
    ]);

    final String structureKey = rfi.structureType
        .replaceAll(RegExp(r'\s+'), '')
        .toLowerCase();
    final bool chainageType = <String>{
      'earthwork',
      'blanketing',
      'tunnel',
      'trackwork',
    }.contains(structureKey);
    final bool layerType =
        structureKey == 'earthwork' || structureKey == 'blanketing';

    final RfiInspectionPdfData data = RfiInspectionPdfData(
      rfiNo: rfi.rfiId,
      rfiCategory: rfi.rfiCategory.isEmpty ? arg.rfiCategory : rfi.rfiCategory,
      inspectionMode: arg.inspectionMode,
      contract: rfi.contract,
      contractor: rfi.field('contractorName'),
      contractorRep: state.contractorRepresentative,
      location: state.location,
      // Part-I labels use RFI form dates, not the PDF upload timestamp.
      conSubmittedOn: rfiPdfServerDate(rfi.field('dateOfSubmission')),
      enggSubmittedOn: isEngineer
          ? rfiPdfInspectionSubmittedOn(
              state.dateOfInspection.trim().isNotEmpty
                  ? state.dateOfInspection
                  : rfi.dateOfInspection,
              rfi.timeOfInspection,
            )
          : '',
      rfiNotRequired: isRfiNotRequired,
      inspectionStatus: isEngineer || isContractorAfterReturn
          ? state.engineerStatus
          : '',
      engineerRemarks: isEngineer || isContractorAfterReturn
          ? state.engineerRemarks
          : '',
      raisedOn: rfiPdfServerDate(rfi.field('createdAt')),
      rfiDescriptionSelected: rfi.rfiDescription,
      rfiDescription: rfi.description,
      structureType: rfi.structureType,
      structure: rfi.structure,
      component: rfi.component,
      element: rfi.element,
      activity: rfi.activity,
      // Work create posts chainageFrom/To/layer; Part-I concat reads them here.
      chainageFrom: chainageType ? rfi.chainageFrom : '',
      chainageTo: chainageType ? rfi.chainageTo : '',
      layer: layerType ? rfi.layer : '',
      enclosures: enclosures,
      inspDescriptionCon: isEngineer
          ? rfi.field('conDescriptionEnclosure')
          : state.contractorDescription,
      inspDescriptionEngg: isEngineer
          ? state.contractorDescription
          : rfi.field('enggDescriptionEnclosure'),
      measurements: state.measurements
          .map(
            (RfiInspectionMeasurementRow m) => RfiPdfMeasurement(
              component: m.component,
              element: m.element,
              activityName: m.activityName,
              description: m.description,
              type: m.type == rfiInspectionNoType ? '' : m.type,
              units: m.units == rfiInspectionNoUnit ? '' : m.units,
              l: m.length,
              b: m.breadth,
              h: m.height,
              weight: m.weight,
              no: m.no,
              total: rfiPdfQuantity(m.totalQty),
            ),
          )
          .toList(),
      workDetails: <List<String>>[
        for (final Map<String, dynamic> w in details.workDetails)
          <String>[
            for (final String key in const <String>[
              'activityName',
              'unit',
              'scope',
              'completedTillDate',
              'inspectionQuantity',
            ])
              '${w[key] ?? ''}',
          ],
      ],
      earthworkDetails: layerType
          ? <(String, String)>[
              for (final (String label, String value) in <(String, String)>[
                (
                  'FDD Test Pit Nos',
                  state.fddTestPitNos.isNotEmpty
                      ? state.fddTestPitNos
                      : rfi.field('fddTestPitNos'),
                ),
                (
                  'Field Compaction (%)',
                  state.fieldCompactionPercentage.isNotEmpty
                      ? state.fieldCompactionPercentage
                      : rfi.field('fieldCompactionPercentage'),
                ),
                (
                  'Manpower Deployment',
                  state.manpowerDeployment.isNotEmpty
                      ? state.manpowerDeployment
                      : rfi.field('manpowerDeployment'),
                ),
                (
                  'M&P Deployment Details',
                  state.mpDeploymentDetails.isNotEmpty
                      ? state.mpDeploymentDetails
                      : rfi.field('mpDeploymentDetails'),
                ),
              ])
                if (value.trim().isNotEmpty) (label, value.trim()),
            ]
          : const <(String, String)>[],
      authorityEngineer: _firstNonEmpty(<String>[
        rfi.field('authorityEngineer'),
        rfi.field('engineerAuthority'),
      ]),
      validationRows: rfiPdfValidationRows(details.validationList),
      contractorImages: conImages,
      engineerImages: enggImages,
    );

    Uint8List? logo;
    try {
      logo = (await rootBundle.load(
        'assets/brand/swr_logo.png',
      )).buffer.asUint8List();
    } on Object {
      logo = null;
    }
    final Uint8List main = await RfiInspectionPdf.build(
      data: data,
      fonts: await RfiInspectionPdfFonts.load(),
      logo: logo,
    );
    // RFI Required = No appends supporting documents only (web RFI-NO).
    return mergeRfiInspectionPdf(
      main: main,
      enclosures: isRfiNotRequired ? const <Uint8List>[] : enclosurePdfs,
      supporting: supporting,
      testReports: isRfiNotRequired ? const <Uint8List>[] : testReports,
    );
  }

  /// When final submit fails the inspection is saved as a draft, as the web
  /// does, so nothing the inspector entered is lost.
  Future<bool> _saveDraftAfterFailedSubmit() async {
    if (!state.hasSelfie) {
      return false;
    }
    try {
      final int id = await _source.saveDraft(
        data: _draftPayload(),
        selfiePath: state.selfiePath!,
      );
      state = state.copyWith(conInspectionId: id);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> uploadSiteImage(String path) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      if (await _useLocalDraft()) {
        final List<String> images = await _saveLocal(siteImagePath: path);
        state = state.copyWith(busy: false, localSiteImages: images);
        return;
      }
      await _source.uploadSiteImage(
        rfiId: arg.rfiId,
        imagePath: path,
        uploadedBy: uploadedBy,
      );
      await refreshDetails();
      state = state.copyWith(busy: false);
    } on Object catch (error) {
      state = state.copyWith(busy: false, error: error);
      rethrow;
    }
  }

  /// Deletes one of this user's site images, then reloads the RFI so the
  /// list matches the server.
  Future<void> deleteSiteImage(String imagePath) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _source.deleteSiteImage(
        rfiId: arg.rfiId,
        imagePath: imagePath,
        uploadedBy: uploadedBy,
      );
      await refreshDetails();
      state = state.copyWith(busy: false);
    } on Object catch (error) {
      state = state.copyWith(busy: false, error: error);
      rethrow;
    }
  }

  Future<void> uploadEnclosure({
    required String filePath,
    required RfiInspectionEnclosure enclosure,
  }) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      if (await _useLocalDraft()) {
        final List<String> images = await _saveLocal(
          enclosurePath: filePath,
          enclosureName: '${enclosure.enclosureId ?? enclosure.enclosureName}',
          enclosureDescription:
              '${enclosure.rfiDescriptionId ?? enclosure.rfiDescription}',
        );
        state = state.copyWith(busy: false, localSiteImages: images);
        return;
      }
      await _source.uploadEnclosure(
        rfiId: arg.rfiId,
        filePath: filePath,
        enclosureName: '${enclosure.enclosureId ?? enclosure.enclosureName}',
        rfiDescription:
            '${enclosure.rfiDescriptionId ?? enclosure.rfiDescription}',
        uploadedBy: uploadedBy,
      );
      await refreshDetails();
      await refreshChecklistCompleteness();
      state = state.copyWith(busy: false);
    } on Object catch (error) {
      state = state.copyWith(busy: false, error: error);
      rethrow;
    }
  }

  Future<Uint8List> downloadEnclosure(String filepath) =>
      _source.downloadEnclosure(filepath);

  /// Deletes one uploaded enclosure file, then reloads the RFI.
  Future<void> deleteEnclosureFile(int enclosureUploadedFileId) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _source.deleteEnclosureFile(
        enclosureUploadedFileId: enclosureUploadedFileId,
        uploadedBy: uploadedBy,
      );
      await refreshDetails();
      await refreshChecklistCompleteness();
      state = state.copyWith(busy: false);
    } on Object catch (error) {
      state = state.copyWith(busy: false, error: error);
      rethrow;
    }
  }

  Future<List<RfiChecklistItem>> loadChecklist(
    RfiInspectionEnclosure enclosure,
  ) async {
    if (ref.read(offlineModeProvider)) {
      final List<RfiChecklistItem> saved = _checklistFromDraft(
        await _localPayload(),
        enclosure,
      );
      if (saved.isNotEmpty) {
        return saved;
      }
      return OfflineReads.checklist(
        ref.read,
        rfiId: arg.rfiId,
        enclosureName: enclosure.enclosureName,
        rfiDescription: enclosure.rfiDescription,
      );
    }
    return _source.fetchChecklistItems(
      enclosureName: enclosure.enclosureName,
      rfiDescription: enclosure.rfiDescription,
      rfiId: arg.rfiId,
    );
  }

  Future<String> saveChecklist({
    required RfiInspectionEnclosure enclosure,
    required List<RfiChecklistItem> items,
    required String gradeOfConcrete,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{
      'rfiId': arg.rfiId,
      'enclosureId': enclosure.enclosureId,
      'rfiDescriptionId': enclosure.rfiDescriptionId,
      'enclosureName': enclosure.enclosureName,
      'rfiDescription': enclosure.rfiDescription,
      'gradeOfConcrete': gradeOfConcrete,
      'uploadedBy': checklistUploadedBy,
      'checklistRows': items
          .map((RfiChecklistItem item) => item.toSaveRowJson())
          .toList(growable: false),
    };
    if (await _useLocalDraft()) {
      await _saveLocal(checklist: body);
      return 'Checklist saved on this phone.';
    }
    return _source.saveChecklist(body);
  }

  Future<bool> _useLocalDraft() async {
    if (ref.read(offlineModeProvider)) {
      return true;
    }
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      return false;
    }
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final draft = await store.openDraft(
      userId: userId,
      module: OfflineModules.draftInspection,
      serverRfiId: '${arg.rfiId}',
    );
    return draft != null;
  }

  Future<List<String>> _saveLocal({
    Map<String, dynamic>? checklist,
    String? siteImagePath,
    String? enclosurePath,
    String? enclosureName,
    String? enclosureDescription,
  }) {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    return OfflineInspectionDraft.save(
      ref,
      userId: userId,
      state: state,
      data: _draftPayload(),
      uploadedBy: uploadedBy,
      expectedStatus: state.details?.rfi.field('rfiStatus'),
      checklist: checklist,
      siteImagePath: siteImagePath,
      enclosurePath: enclosurePath,
      enclosureName: enclosureName,
      enclosureDescription: enclosureDescription,
    );
  }

  Future<Map<String, dynamic>?> _localPayload() {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    return OfflineInspectionDraft.read(
      ref,
      userId: userId,
      rfiId: arg.rfiId,
    );
  }

  List<RfiChecklistItem> _checklistFromDraft(
    Map<String, dynamic>? payload,
    RfiInspectionEnclosure enclosure,
  ) {
    if (payload == null) {
      return const <RfiChecklistItem>[];
    }
    final Object? rows = payload['checklists'];
    if (rows is! List) {
      return const <RfiChecklistItem>[];
    }
    for (final dynamic row in rows) {
      if (row is! Map) {
        continue;
      }
      final Object? body = row['body'];
      if (body is! Map) {
        continue;
      }
      if ('${body['enclosureName']}' == enclosure.enclosureName &&
          '${body['rfiDescription']}' == enclosure.rfiDescription) {
        return parseRfiChecklistItems(body['checklistRows']);
      }
    }
    return const <RfiChecklistItem>[];
  }

  Future<void> _applyLocalDraft() async {
    final Map<String, dynamic>? payload = await _localPayload();
    if (payload == null) {
      return;
    }
    final Object? ui = payload['ui'];
    if (ui is! Map) {
      return;
    }
    final Map<String, dynamic> map = Map<String, dynamic>.from(ui);
    final Object? rawRows = map['measurements'];
    final List<RfiInspectionMeasurementRow> measurements = rawRows is List
        ? rawRows
              .whereType<Map>()
              .map(
                (Map row) => RfiInspectionMeasurementRow(
                  activityName: '${row['activityName'] ?? ''}',
                  component: '${row['component'] ?? ''}',
                  element: '${row['element'] ?? ''}',
                  description: '${row['description'] ?? ''}',
                  activityIdFk: row['activityIdFk'] is int
                      ? row['activityIdFk'] as int
                      : int.tryParse('${row['activityIdFk']}'),
                  type: '${row['type'] ?? 'Select'}',
                  units: '${row['units'] ?? 'Select U'}',
                  length: '${row['length'] ?? ''}',
                  breadth: '${row['breadth'] ?? ''}',
                  height: '${row['height'] ?? ''}',
                  weight: '${row['weight'] ?? ''}',
                  no: '${row['no'] ?? ''}',
                  totalQty: row['totalQty'] is num
                      ? (row['totalQty'] as num).toDouble()
                      : double.tryParse('${row['totalQty']}') ?? 0,
                ),
              )
              .toList(growable: false)
        : const <RfiInspectionMeasurementRow>[];
    final List<String> images = <String>[];
    final Object? site = payload['siteImages'];
    if (site is List) {
      for (final dynamic item in site) {
        if (item is Map && item['path'] != null) {
          images.add('${item['path']}');
        }
      }
    }
    final String selfie = '${payload['selfiePath'] ?? ''}';
    state = state.copyWith(
      selfiePath: selfie.isEmpty ? null : selfie,
      chainage: '${map['chainage'] ?? state.chainage}',
      location: '${map['location'] ?? state.location}',
      contractorRepresentative:
          '${map['representative'] ?? state.contractorRepresentative}',
      contractorDescription:
          '${map['contractorDescription'] ?? state.contractorDescription}',
      testInSiteLab: '${map['testInSiteLab'] ?? state.testInSiteLab}',
      engineerStatus: '${map['engineerStatus'] ?? state.engineerStatus}',
      engineerRemarks: '${map['engineerRemarks'] ?? state.engineerRemarks}',
      measurements: measurements.isEmpty ? null : measurements,
      localSiteImages: images,
    );
  }

  bool isStep2Valid() {
    if (state.location.trim().isEmpty) {
      return false;
    }
    final bool hasMeasurement = state.measurements.any(
      (RfiInspectionMeasurementRow m) =>
          m.type != 'Select' && m.units != 'Select U' && m.totalQty > 0,
    );
    if (!hasMeasurement) {
      return false;
    }
    if (rfiRoleIsContractorSide(role) && state.testInSiteLab == 'Select') {
      return false;
    }
    // CON must upload Lab/Site PDF; ENGG may rely on the server copy CON
    // already submitted (web finalSubmit: selfie + data only, no testReport).
    if (rfiInspectionRequiresTestReport(state.testInSiteLab) &&
        !hasTestReportForSubmit) {
      return false;
    }
    // Enclosure rule: fail closed while checking or any enclosure unsatisfied.
    if (state.checklistChecking || !state.checklistComplete) {
      return false;
    }
    if (!hasRequiredSiteMedia) {
      return false;
    }
    return true;
  }

  /// Role-aware site media: CON needs `conSiteImgs`; ENGG needs `enggSiteImgs`
  /// (both roles upload via the same Step 2 section).
  bool get hasRequiredSiteMedia {
    final RfiInspectionDetailRfi? rfi = state.details?.rfi;
    if (rfi == null) {
      return false;
    }
    if (state.localSiteImages.isNotEmpty) {
      return true;
    }
    if (rfiRoleIsContractorSide(role)) {
      return rfi.conSiteImgs.isNotEmpty;
    }
    return rfi.enggSiteImgs.isNotEmpty;
  }

  /// User-facing reason when [hasRequiredSiteMedia] is false.
  String? siteMediaIncompleteMessage() {
    if (hasRequiredSiteMedia) {
      return null;
    }
    return 'Please upload at least one site image or video before submitting.';
  }

  /// Same JSON as web `/rfi/saveDraft` (and `/rfi/finalSubmit` `data`).
  Map<String, dynamic> _draftPayload() => _submitPayload();

  /// The multipart `data` JSON for saveDraft / finalSubmit, matching the web.
  Map<String, dynamic> _submitPayload() {
    final bool earthwork = showsEarthworkInspectionFields;
    return buildRfiFinalSubmitPayload(
      inspectionId: isEngineer
          ? int.tryParse(state.details?.rfi.field('enggInspectionId') ?? '')
          : state.conInspectionId,
      rfiId: arg.rfiId,
      uploadedBy: submitUploadedBy,
      location: state.location,
      chainage: state.chainage,
      nameOfRepresentative: state.contractorRepresentative,
      measurements: state.measurements
          .map(
            (RfiInspectionMeasurementRow m) => RfiSubmitMeasurement(
              activityIdFk: m.activityIdFk,
              activityName: m.activityName,
              component: m.component,
              element: m.element,
              measurementType: m.type == rfiInspectionNoType ? '' : m.type,
              units: m.units == rfiInspectionNoUnit ? '' : m.units,
              length: m.length,
              breadth: m.breadth,
              height: m.height,
              weight: m.weight,
              no: m.no,
              totalQty: m.totalQty,
            ),
          )
          .toList(growable: false),
      testInsiteLab: _mapTestType(state.testInSiteLab),
      // Engineer always sends status/remarks. After a return, the contractor
      // resubmit keeps Returned_For_Rectification + engineerRemarks (web
      // capture); a first-pass contractor submit still sends null.
      inspectionStatus: isEngineer || isContractorAfterReturn
          ? state.engineerStatus
          : null,
      engineerRemarks: isEngineer || isContractorAfterReturn
          ? state.engineerRemarks
          : null,
      descriptionEnclosure: state.contractorDescription,
      supportingDescriptions: rfiSupportingUploads(
        state.supportingDocuments,
      ).map((RfiLocalSupportingDoc d) => d.description).toList(growable: false),
      inspectionMode: arg.inspectionMode,
      includeEarthworkFields: earthwork,
      fddTestPitNos: state.fddTestPitNos,
      fieldCompactionPercentage: state.fieldCompactionPercentage,
      manpowerDeployment: state.manpowerDeployment,
      mpDeploymentDetails: state.mpDeploymentDetails,
    );
  }

  /// A type with a single unit (Number → Nos, Percent → %) picks it; others
  /// wait for the inspector to choose, like the Work RFI form.
  static String _defaultUnit(String type) {
    final List<String> units = workRfiUnitsFor(type);
    return units.length == 1 ? units.first : rfiInspectionNoUnit;
  }

  static double _computeQty(RfiInspectionMeasurementRow row) {
    final double l = double.tryParse(row.length) ?? 0;
    final double b = double.tryParse(row.breadth) ?? 0;
    final double h = double.tryParse(row.height) ?? 0;
    final double w = double.tryParse(row.weight) ?? 0;
    final double n = double.tryParse(row.no) ?? 1;
    return switch (row.type) {
      'Area' => l * b * n,
      'Length' => l * n,
      'Volume' => l * b * h * n,
      'Number' => double.tryParse(row.no) ?? 0,
      'Weight' => w * n,
      'Percent' => double.tryParse(row.no) ?? 0,
      _ => 0,
    };
  }

  static String _displayTestType(String raw) {
    final String value = raw.trim().toUpperCase();
    return switch (value) {
      'VISUAL' => 'Visual',
      'LAB_TEST' || 'LAB TEST' => 'Lab Test',
      'SITE_TEST' || 'SITE TEST' => 'Site Test',
      _ => raw.trim().isEmpty ? 'Visual' : raw.trim(),
    };
  }

  static String _firstNonEmpty(List<String> values) => rfiFirstNonEmpty(values);

  static String? _mapTestType(String value) {
    return switch (value) {
      'Visual' => 'VISUAL',
      'Lab Test' => 'LAB_TEST',
      'Site Test' => 'SITE_TEST',
      'Select' => null,
      _ => value.isEmpty ? null : value,
    };
  }
}

/// A failed final submit, and whether the draft backup was saved.
class RfiSubmitFailure implements Exception {
  const RfiSubmitFailure(this.cause, {required this.draftSaved});

  final Object cause;
  final bool draftSaved;

  @override
  String toString() => cause.toString();
}

/// Error text for a failed submit, saying whether the draft backup worked.
String rfiSubmitFailureMessage(Object error) {
  if (error is! RfiSubmitFailure) {
    return rfiInspectionErrorMessage(error);
  }
  final String reason = rfiInspectionErrorMessage(error.cause);
  return error.draftSaved
      ? '$reason\n\nYour inspection was saved as a draft.'
      : '$reason\n\nThe draft could not be saved either. Please try again.';
}

/// Placeholder shown before a unit is chosen.
const String rfiInspectionNoUnit = 'Select U';

/// Placeholder shown before a measurement type is chosen.
const String rfiInspectionNoType = 'Select';

/// Units offered for [type]: the same list as the Work RFI form (so a saved
/// "Nos", "m²" or "MT" is always present), plus [current] if the server sent
/// something else. Every dropdown value is therefore one of its items.
List<String> rfiInspectionUnitOptions(String type, String current) {
  final List<String> options = <String>[
    rfiInspectionNoUnit,
    ...workRfiUnitsFor(type),
  ];
  final String value = current.trim();
  if (value.isNotEmpty && !options.contains(value)) {
    options.add(value);
  }
  return options;
}

/// Measurement types for the dropdown, plus [current] if it is unknown.
List<String> rfiInspectionTypeOptions(String current) {
  final List<String> options = <String>[
    rfiInspectionNoType,
    ...workRfiMeasurementTypes,
  ];
  final String value = current.trim();
  if (value.isNotEmpty && !options.contains(value)) {
    options.add(value);
  }
  return options;
}

/// Tests in Site/Lab choices, plus [current] if the server sent another.
List<String> rfiInspectionTestOptions(String current) {
  final List<String> options = <String>['Visual', 'Lab Test', 'Site Test'];
  final String value = current.trim();
  if (value.isNotEmpty && !options.contains(value)) {
    options.add(value);
  }
  return options;
}

/// Lab Test and Site Test both require a PDF `testReport` multipart (web).
bool rfiInspectionRequiresTestReport(String testInSiteLab) {
  final String value = testInSiteLab.trim().toUpperCase().replaceAll('_', ' ');
  return value == 'LAB TEST' || value == 'SITE TEST';
}

/// Whether Step 2 has a Lab/Site test report: a local pick, or the server
/// path CON already uploaded (ENGG View/Download / finalSubmit without file).
bool rfiInspectionHasTestReport({
  required String testInSiteLab,
  String? localTestReportPath,
  String serverTestReportPath = '',
}) {
  if (!rfiInspectionRequiresTestReport(testInSiteLab)) {
    return true;
  }
  if (localTestReportPath != null && localTestReportPath.trim().isNotEmpty) {
    return true;
  }
  return serverTestReportPath.trim().isNotEmpty;
}

/// Steps of the inspection submit, shown like the web's progress modal.
enum RfiSubmitStep {
  session('Verifying session'),
  pdf('Generating Inspection PDF'),
  upload('Uploading Inspection PDF'),
  stamp('E-Sign / Stamping in progress'),
  finalize('Finalizing inspection'),
  rectifyPrepare('Preparing rectification return'),
  rectifySend('Sending back for rectification');

  const RfiSubmitStep(this.label);

  final String label;
}

enum RfiStepStatus { waiting, active, done, skipped, failed }

/// A submit that stopped at [step].
class RfiSubmitStepFailure implements Exception {
  const RfiSubmitStepFailure(this.step, this.cause, {this.draftSaved = false});

  final RfiSubmitStep step;
  final Object cause;
  final bool draftSaved;

  @override
  String toString() => cause.toString();
}

/// The web's per-step error text.
String rfiSubmitStepMessage(RfiSubmitStepFailure failure) {
  final String reason = rfiInspectionErrorMessage(failure.cause);
  return switch (failure.step) {
    RfiSubmitStep.session => 'Your session has expired. Please log in again.',
    RfiSubmitStep.pdf => 'PDF generation failed: $reason',
    RfiSubmitStep.upload => 'Upload Inspection Pdf failed: $reason',
    RfiSubmitStep.stamp => 'E-sign failed: $reason',
    RfiSubmitStep.rectifyPrepare ||
    RfiSubmitStep.rectifySend => 'Return for rectification failed: $reason',
    RfiSubmitStep.finalize =>
      'PDF was uploaded and signed, but final submit failed: $reason'
          '${failure.draftSaved ? '\n\nYour inspection was saved as a draft.' : ''}',
  };
}

/// The steps shown for a submit, like the web's step list.
List<RfiSubmitStep> rfiSubmitSteps({required bool rectification}) =>
    rectification
    ? const <RfiSubmitStep>[
        RfiSubmitStep.rectifyPrepare,
        RfiSubmitStep.rectifySend,
      ]
    : const <RfiSubmitStep>[
        RfiSubmitStep.session,
        RfiSubmitStep.pdf,
        RfiSubmitStep.upload,
        RfiSubmitStep.stamp,
        RfiSubmitStep.finalize,
      ];

const String rfiInspectionAccepted = 'Accepted';
const String rfiInspectionRejected = 'Rejected';
const String rfiReturnForRectification = 'Returned_For_Rectification';

/// First non-blank trimmed value, or empty.
String rfiFirstNonEmpty(List<String> values) {
  for (final String value in values) {
    if (value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return '';
}

/// Maps server inspectionStatus / workflow status into engineer dropdown values.
String rfiNormalizeEngineerStatus(String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return '';
  }
  final String upper = text.toUpperCase().replaceAll(' ', '_');
  if (upper == 'ACCEPTED') {
    return rfiInspectionAccepted;
  }
  if (upper == 'REJECTED') {
    return rfiInspectionRejected;
  }
  if (upper.contains('RECTIF') || upper.contains('RETURN')) {
    return rfiReturnForRectification;
  }
  return text;
}

/// Engineer decision from rfi-details: prefer `inspectionStatus`, then the
/// workflow `status` when it is Under Con Rectification (return path).
String rfiEngineerDecisionRaw(RfiInspectionDetailRfi rfi) {
  final String inspection = rfi.field('inspectionStatus');
  if (inspection.trim().isNotEmpty) {
    return inspection;
  }
  final String workflow = rfi.field('status');
  final String upper = workflow.toUpperCase().replaceAll(' ', '_');
  if (upper == 'UNDER_CON_RECTIFICATION' ||
      upper.contains('RETURN') ||
      (upper.contains('RECTIF') && upper.contains('CON'))) {
    return workflow;
  }
  return '';
}

/// "Remarks By Client" text from rfi-details.
///
/// Submit/PDF use `engineerRemarks`; the details payload stores the same
/// value as `aeRemarks` (same naming as checklist `aeRemark`).
String rfiClientRemarksFromRfi(RfiInspectionDetailRfi rfi) {
  return rfiFirstNonEmpty(<String>[
    rfi.field('aeRemarks'),
    rfi.field('aeRemark'),
    rfi.field('enggRemarks'),
    rfi.field('engineerRemarks'),
    rfi.field('remarksByClient'),
    rfi.field('enggRemark'),
    rfi.field('clientRemarks'),
  ]);
}

/// Engineer status choices; Return For Rectification is online only.
List<(String, String)> rfiEngineerStatusOptions({required bool offline}) =>
    <(String, String)>[
      (rfiInspectionAccepted, 'Accepted'),
      (rfiInspectionRejected, 'Rejected'),
      if (!offline) (rfiReturnForRectification, 'Return For Rectification'),
    ];

/// Web validation before an engineer submit; null when it may go ahead.
String? rfiEngineerSubmitError(RfiInspectionFlowState state) {
  if (state.engineerStatus.trim().isEmpty) {
    return 'Please select Inspection Status!';
  }
  if (state.engineerStatus != rfiInspectionAccepted &&
      state.engineerRemarks.trim().isEmpty) {
    final String label = state.engineerStatus == rfiReturnForRectification
        ? 'Returned For Rectification'
        : state.engineerStatus;
    return 'Remarks are mandatory when Inspection is $label!';
  }
  return null;
}

/// Stamping runs only when the RFI is required (web: `!isRfiNotRequired`).
bool rfiRequiresStamp(String isRfiRequired) =>
    isRfiRequired.trim().toLowerCase() != 'no';

/// "13/11/2026 12:47", like the web's en-GB timestamp without the comma.
String rfiPdfTimestamp(DateTime time) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year} '
      '${two(time.hour)}:${two(time.minute)}';
}

/// rfi-details `createdAt` ("13-11-2026 11:02") shown as "13/11/2026 11:02".
String rfiPdfServerDate(String raw) {
  final RegExpMatch? m = RegExp(
    r'^(\d{2})-(\d{2})-(\d{4})(.*)$',
  ).firstMatch(raw.trim());
  if (m == null) {
    return raw.trim();
  }
  return '${m[1]}/${m[2]}/${m[3]}${m[4]}';
}

/// Engineer Submitted On: date of inspection (+ time when present).
String rfiPdfInspectionSubmittedOn(String date, String time) {
  final String formatted = rfiPdfServerDate(date);
  if (formatted.isEmpty) {
    return '';
  }
  final String clock = time.trim();
  if (clock.isEmpty) {
    return formatted;
  }
  return '$formatted $clock';
}

String rfiPdfQuantity(double value) {
  if (value == 0) {
    return '';
  }
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}

/// Validation history rows: No., Type, Validated By, Status, On, Remarks.
List<List<String>> rfiPdfValidationRows(List<Map<String, dynamic>> list) {
  String text(Object? v) => v == null ? '' : '$v'.trim();
  return <List<String>>[
    for (int i = 0; i < list.length; i++)
      <String>[
        '${i + 1}',
        text(list[i]['validationType']),
        text(list[i]['validatorName'] ?? list[i]['validatedByUserName']),
        text(list[i]['status']).replaceAll('_', ' '),
        text(list[i]['validatedOn'] ?? list[i]['sentForValidationAt']),
        <String>[
          if (text(list[i]['remarks']).isNotEmpty)
            'Remarks: ${text(list[i]['remarks'])}',
          if (text(list[i]['comment']).isNotEmpty)
            'Comment: ${text(list[i]['comment'])}',
        ].join('\n'),
      ],
  ];
}

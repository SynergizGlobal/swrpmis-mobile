class ApiConstants {
  const ApiConstants._();

  static const String loginPath = '/login';
  static const String logoutPath = '/logout';
  static const String sessionCheckPath = '/session-check';
  static const String forgotSendOtpPath = '/api/forgot/send-otp';
  static const String forgotVerifyOtpPath = '/api/forgot/verify-otp';
  static const String forgotResetPasswordPath = '/api/forgot/reset-password';
  static const String projectsListPath = '/projects/api/getProjectList';

  /// Compact project id/name list used by Structure (and similar) forms.
  static const String projectsGetProjectsPath = '/projects/api/getProjects';
  static const String projectTypesPath = '/projects/api/projectTypes';
  static const String structuresAllProjectSummariesPath =
      '/structures/allProjectSummaries';
  static const String structuresTypesPath = '/structures/types';
  static const String structuresSaveOrUpdatePath = '/structures/saveOrUpdate';

  static String structuresProjectChainagePath(String projectId) =>
      '/structures/project-chainage/${Uri.encodeComponent(projectId.trim())}';

  static String structuresFullPath(String projectId) =>
      '/structures/full/${Uri.encodeComponent(projectId.trim())}';

  static const String projectDivisionsPath = '/projects/api/divisions';
  static const String projectRailwayZonesPath = '/projects/api/railwayZones';
  static const String projectSectionsPath = '/projects/api/sections';
  static const String projectYearListPath = '/projects/api/yearList';
  static const String projectCheckNamePath = '/projects/api/checkProjectName';
  static const String projectGetDivisionsPath = '/projects/api/get-divisions';
  static const String projectAddPath = '/projects/api/addProject';
  static const String projectUpdatePath = '/projects/api/updateProject';
  static const String projectDeletePath = '/projects/api/deleteProject';
  static const String projectUploadChainagesPath = '/projects/upload-chainages';
  static const String usersByTypePath = '/projects/api/usersByType';
  static const String projectListByTypePath =
      '/projects/api/getProjectListByType';
  static const String executionProgressPath = '/execution/progress';

  /// GET `?projectId=` → site photos rows for Project Overview → Site Images.
  static const String sitePhotosDisplayPath = '/execution/site-photos-display';

  /// GET `?fromDate=&toDate=&date=&projectId=` → Daily Progress Report rows.
  /// Response is typically a JSON array of structure-level progress objects.
  static const String dailyProgressPath = '/execution/daily-progress';

  /// GET `?projectId=` → Project Overview → Exception Report (structure-wise).
  static const String exceptionReportPath = '/api/exception-report';

  /// GET structure detail for Exception Report View action.
  static String exceptionReportStructurePath(int structureId) =>
      '/api/exception-report/structures/$structureId';

  /// Web Site Photos storage prefix (React appends
  /// `{REACT_APP_API_URL}/Rfi-Storage/uploads/siteImages/` + filename).
  static const String sitePhotosStorageDir = 'Rfi-Storage/uploads/siteImages';

  /// Relative path for site / RFI site-image bytes.
  ///
  /// [fileName] may be a bare uuid name, a storage-relative path, a legacy
  /// `STRUCTURE_FILES/...` path, or a full URL — only the basename is used.
  /// Path segments are percent-encoded (spaces → `%20`; `_` / `.` stay literal).
  static String structureFilePath(String fileName) =>
      '/$sitePhotosStorageDir/${Uri.encodeComponent(structurePhotoFileName(fileName))}';

  /// Absolute URL matching web: `{baseUrl}/Rfi-Storage/uploads/siteImages/{name}`.
  static String sitePhotoUrl(String baseUrl, String fileName) {
    final String base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return '$base${structureFilePath(fileName)}';
  }

  /// Normalizes list-API / Compare photo values into a storage basename.
  static String structurePhotoFileName(String fileName) {
    String trimmed = fileName.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    if (trimmed.contains('://')) {
      final Uri? uri = Uri.tryParse(trimmed);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        trimmed = uri.pathSegments.last;
      }
    }
    trimmed = trimmed.split('?').first.split('#').first.trim();
    trimmed = trimmed.replaceAll('\\', '/');
    for (final String marker in <String>[
      'Rfi-Storage/uploads/siteImages/',
      'rfi-storage/uploads/siteimages/',
      'STRUCTURE_FILES/',
    ]) {
      final int markerIndex = trimmed.toLowerCase().lastIndexOf(
        marker.toLowerCase(),
      );
      if (markerIndex >= 0) {
        trimmed = trimmed.substring(markerIndex + marker.length);
        break;
      }
    }
    final int slash = trimmed.lastIndexOf('/');
    if (slash >= 0 && slash < trimmed.length - 1) {
      trimmed = trimmed.substring(slash + 1);
    }
    try {
      trimmed = Uri.decodeComponent(trimmed);
    } on FormatException {
      // Keep the raw segment when it is not valid percent-encoding.
    }
    return trimmed.trim();
  }

  static const String reportFormsPath = '/forms/api/getReportForms';
  static const String updateFormsPath = '/forms/api/getUpdateForms';
  static const String activitiesExportProjectsPath =
      '/api/activities-export/projects';
  static const String activitiesExportContractsPath =
      '/api/activities-export/contracts';
  static const String activitiesExportGeneratePath =
      '/api/activities-export/generate';

  /// Reports → Progress Report → TPC Status Report.
  /// POST body `{}` → downloadable report file.
  static const String tpcStatusReportPath =
      '/api/activities-export/tpc-status-report';

  /// Reports → Progress Report → Station Improvement Progress Report.
  /// POST body `{}` → downloadable report file.
  static const String stationImprovementsReportPath =
      '/api/activities-export/station-improvements-report';

  /// Reports → Contracts → Contract Detail.
  static const String contractDetailProjectsPath =
      '/contract-report/ajax/getProjectListInContractReport';
  static const String contractDetailContractsPath =
      '/contract-report/ajax/getContractListInContractReport';
  static const String contractDetailContractorsPath =
      '/contract-report/ajax/getContractorsListInContractReport';
  static const String contractDetailHodsPath =
      '/contract-report/ajax/getHODListInContractReport';
  static const String contractDetailWorkStatusPath =
      '/contract-report/ajax/getStatsuListInContractReport';
  static const String contractDetailContractStatusPath =
      '/contract-report/ajax/getContractStatusListInContractReport';
  static String contractDetailGeneratePath(String contractId) =>
      '/contract-report/generate-contract-detail-report/$contractId';

  /// Reports → Contracts → List of Contracts (report_no=7).
  static const String listOfContractsGeneratePath =
      '/contract-report/generate-list-of-contracts-report';

  /// Reports → Contracts → BG/Insurance Report (contract-report/8).
  static const String bgInsuranceProjectListPath =
      '/contract-report/api/getProjectList';
  static const String bgInsuranceGeneratePath =
      '/contract-report/generate-bg-insurance-report';

  /// Reports → Contracts → Date of Completion / Contract Completion Report
  /// (contract-report/9, report_no=9).
  static const String contractCompletionGeneratePath =
      '/contract-report/generate-contract-completion-report';

  /// Reports → Contracts → BG Contractual Letters (formId 1369).
  /// Note: path is under `/ajax/...`, not `/contract-report/...`.
  static const String bgContractualLettersPath =
      '/ajax/generate-bg-contractual-letters';

  /// Reports → Contracts → List of Contractors (separate menu item).
  /// POST body `{}` → downloadable report file.
  static const String contractorsListReportPath =
      '/contract-report/contractorslist';

  /// Reports → Issues → Issues Summary Report.
  /// GET → downloadable report file. Path segment `ALL` is required.
  static const String issuesSummaryReportPath =
      '/api/issues-report/issues-summary-report/ALL';

  static const String issueContractsFilterPath =
      '/issue/ajax/getContractsListFilterInIssue';
  static const String issueResponsibleOrgFilterPath =
      '/issue/ajax/getResponsibleOrganizationListFilterInIssue';
  static const String issueHodFilterPath =
      '/issue/ajax/getHODListFilterInIssue';
  static const String issueDepartmentsFilterPath =
      '/issue/ajax/getDepartmentsListFilterInIssue';
  static const String issueCategoryFilterPath =
      '/issue/ajax/getCategoryListFilterInIssue';
  static const String issueStatusFilterPath =
      '/issue/ajax/getStatusListFilterInIssue';
  static const String issueListPath = '/issue/ajax/getIssuesList';
  static const String issueAddFormPath = '/issue/ajax/form/add-issue-form';
  static const String issueDetailPath = '/issue/ajax/form/get-issue/issue';
  static const String issueFormContractsPath =
      '/issue/ajax/getContractsListForIssuesForm';
  static const String issueFormStructureTypesPath =
      '/issue/ajax/getStructureTypeListForIssue';
  static const String issueFormCategoriesPath =
      '/issue/ajax/getIssueCategoryListForIssuesForm';
  static const String issueFormTitlesPath =
      '/issue/ajax/getIssueTitlesListForIssuesForm';
  static const String issueFormStructuresPath =
      '/issue/ajax/getStructureListForIssue';
  static const String issueFormComponentsPath =
      '/issue/ajax/getComponentListForIssue';
  static const String issueAddPath = '/issue/add-issue';
  static const String issueUpdatePath = '/issue/update-issue';
  static const String issueVerifyPath = '/issue/verify-issue';

  /// Storage directory for issue attachments:
  /// `{base}/ISSUE_FILES/{issueId}/{fileName}`.
  static const String issueFilesDir = 'ISSUE_FILES';

  /// Resolves an existing issue attachment to `{base}/ISSUE_FILES/{issueId}/{fileName}`
  /// with path-segment URL encoding (without double-encoding).
  static String issueFileUrl(String baseUrl, String issueId, String fileName) {
    final String trimmed = fileName.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final String base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final String id = issueId.trim();
    final String clean = trimmed.replaceAll('\\', '/');
    final List<String> rawSegments = clean
        .split('/')
        .where((String part) => part.isNotEmpty)
        .toList(growable: false);
    if (rawSegments.isEmpty) {
      return '';
    }

    final List<String> pathSegments;
    if (rawSegments.first == issueFilesDir) {
      pathSegments = rawSegments;
    } else if (id.isNotEmpty &&
        rawSegments.first == id &&
        rawSegments.length > 1) {
      pathSegments = <String>[issueFilesDir, ...rawSegments];
    } else if (id.isNotEmpty) {
      pathSegments = <String>[issueFilesDir, id, ...rawSegments];
    } else {
      pathSegments = <String>[issueFilesDir, ...rawSegments];
    }
    final String encodedPath = pathSegments
        .map(_encodeIssuePathSegment)
        .join('/');
    return '$base/$encodedPath';
  }

  static String _encodeIssuePathSegment(String segment) {
    String decoded;
    try {
      decoded = Uri.decodeComponent(segment);
    } on ArgumentError {
      decoded = segment;
    }
    return Uri(pathSegments: <String>[decoded]).toString();
  }

  static const String designContractFilterPath =
      '/design/ajax/getContractListFilterInDesign';
  static const String designStructureFilterPath =
      '/design/ajax/getStructureListFilterInDesign';
  static const String designDrawingTypeFilterPath =
      '/design/ajax/getDrawingTypeListFilterInDesign';
  static const String designListPath = '/design/ajax/getDesignsList';
  static const String designUploadsListPath =
      '/design/ajax/getDesignUploadsList';
  static const String designDownloadTemplatePath =
      '/design/download-design-template';
  static const String designUploadDesignsPath = '/design/upload-designs';
  static const String designUploadDownloadPath =
      '/design/ajax/downloadUploadedDesignData';
  static const String utilityShiftingLocationFilterPath =
      '/utility-shifting/ajax/getLocationListFilter';
  static const String utilityShiftingCategoryFilterPath =
      '/utility-shifting/ajax/getUtilityCategoryListFilter';
  static const String utilityShiftingTypeFilterPath =
      '/utility-shifting/ajax/getUtilityTypeListFilter';
  static const String utilityShiftingStatusFilterPath =
      '/utility-shifting/ajax/getStatusListFilter';
  static const String utilityShiftingListPath =
      '/utility-shifting/ajax/getUtilityShiftingList';
  static const String utilityShiftingUploadsListPath =
      '/utility-shifting/ajax/getUtilityShiftingUploadsList';
  static const String utilityShiftingTemplatePath =
      '/utility-shifting/utility-shifting-template';
  static const String utilityShiftingUploadPath =
      '/utility-shifting/upload-utility-shifting';
  static const String utilityShiftingAddFormPath =
      '/utility-shifting/ajax/form/add-utility-shifting';
  static const String utilityShiftingReqStageListPath =
      '/utility-shifting/ajax/getReqStageListForUSForm';
  static const String utilityShiftingImpactedElementListPath =
      '/utility-shifting/ajax/getImpactedElementListForUSForm';
  static const String utilityShiftingAddPath =
      '/utility-shifting/addUtilityShifting';
  static const String utilityShiftingGetPath =
      '/utility-shifting/ajax/form/get-utility-shifting/get-utility-shifting';
  static const String utilityShiftingUpdatePath =
      '/utility-shifting/updateUtilityShifting';

  /// Works → Update Structure / Structure Form (distinct from `/structures/*`).
  static const String structureFormContractsFilterPath =
      '/ajax/getContractsFilterListInStructure';
  static const String structureFormStructureTypeFilterPath =
      '/ajax/getStructureTypeListForFilter';
  static const String structureFormWorkStatusFilterPath =
      '/ajax/getWorkStatusListInStructure';
  static const String structureFormListPath = '/ajax/getStructuresList';
  static const String structureFormGetPath = '/get-structure-form';
  static const String structureFormContractsForProjectPath =
      '/ajax/getContractsListForStructureFrom';
  static const String structureFormUpdatePath = '/update-structure-form';

  /// Update Forms → Contracts / Tenders.
  static const String contractProjectsFilterPath =
      '/contract/ajax/getProjectsFilterListInContract';
  static const String contractHodFilterPath =
      '/contract/ajax/getDesignationsFilterListInContract';
  static const String contractDyHodFilterPath =
      '/contract/ajax/getDyHODDesignationsFilterListInContract';
  static const String contractContractorsFilterPath =
      '/contract/ajax/getContractorsFilterListInContract';
  static const String contractStatusFilterPath =
      '/contract/ajax/getContractStatusFilterListInContract';
  static const String contractWorkStatusFilterPath =
      '/contract/ajax/getStatusFilterListInContract';
  static const String contractListPath = '/contract/ajax/getContracts';
  static const String contractAddFormPath = '/contract/add-contract-form';
  static const String contractFormStatusPath =
      '/contract/ajax/getContractStatusListFormContractFom';

  /// Best-effort save path (QA read-only; confirm against live network if needed).
  static const String contractAddPath = '/contract/addContract';

  /// Update Forms → Contractor / Traders → Contractor.
  static const String contractorsPath = '/contractors';
  static const String contractorsSpecializationsPath =
      '/contractors/specializations';

  static String contractorByIdPath(String contractorId) =>
      '/contractors/${Uri.encodeComponent(contractorId.trim())}';

  static const String materialReceiptListPath =
      '/material-receipt/ajax/getMaterialReceipts';
  static const String materialReceiptFilterOptionsPath =
      '/material-receipt/ajax/getMaterialReceiptFilterOptions';

  static String materialReceiptViewPath(String receiptId) =>
      '/material-receipt/view/${Uri.encodeComponent(receiptId.trim())}';

  static String materialReceiptDownloadDocumentPath(int docId) =>
      '/material-receipt/download-document/$docId';

  static const String materialReceiptDropdownProjectsPath =
      '/material-receipt/dropdown-projects';
  static const String materialReceiptDropdownMaterialsPath =
      '/material-receipt/dropdown-materials';
  static const String materialReceiptDropdownSectionsPath =
      '/material-receipt/dropdown-sections';
  static const String materialReceiptDropdownContractsPath =
      '/material-receipt/dropdown-contracts';
  static const String materialReceiptDocumentsByMaterialPath =
      '/material-receipt/documents-by-material';
  static const String materialReceiptSavePath = '/material-receipt/save';
  static const String materialReceiptDownloadTemplatePath =
      '/material-receipt/download-template';

  static const String qualityTestObligationsPath =
      '/api/quality/test-obligations';

  static String qualityTestObligationDetailPath(int id) =>
      '/api/quality/test-obligations/$id';

  static String qualityTestObligationTraceabilityPath(int id) =>
      '/traceability/test-obligation/$id';

  /// Rich obligation payload used by NCR reference panel.
  static String qualityTestObligationDetailViewPath(int id) =>
      '/api/quality/test-obligations/$id/detail';

  /// Quality Control Summary Tests Report — contracts for a project.
  static const String qualityTestObligationContractsPath =
      '/api/quality/test-obligations/contracts';

  /// Quality Control Summary Tests Report payload.
  static const String qualitySummaryReportPath = '/api/quality/summary-report';

  /// Reports → Quality → RFI Summary Report.
  static const String rfiSummaryProjectsPath = '/api/rfi-summary/projects';
  static const String rfiSummaryContractsPath = '/api/rfi-summary/contracts';
  static const String rfiSummaryCategoriesPath = '/api/rfi-summary/categories';
  static const String rfiSummaryDateRangePath = '/api/rfi-summary/date-range';
  static const String rfiSummaryReportExcelPath =
      '/api/rfi-summary/report/excel';
  static const String rfiSummaryReportPdfPath = '/api/rfi-summary/report/pdf';

  /// Reports → Issues → Pending Issues Report (formId 296 / issues-report).
  static const String pendingIssuesHodListPath =
      '/api/issues-report/getHodList';
  static const String pendingIssuesContractListPath =
      '/api/issues-report/getContractList';
  static const String pendingIssuesGeneratePath =
      '/api/issues-report/generate-pending';

  /// Reports → Issues → Issue Details Report (formId 298 / issue-details-report).
  /// HOD + Contract lists reuse [pendingIssuesHodListPath] /
  /// [pendingIssuesContractListPath] with body `{}`.
  static const String issueDetailsStatusListPath =
      '/api/issues-report/status-list';
  static const String issueDetailsLocationListPath =
      '/api/issues-report/location-list';
  static const String issueDetailsCategoryListPath =
      '/api/issues-report/category-list';
  static const String issueDetailsTitleListPath =
      '/api/issues-report/title-list';
  static const String issueDetailsGeneratePath =
      '/api/issues-details-report/generate';

  /// Reports → Land Acquisition (formId 1316 / la-report).
  static const String landReportProjectListPath =
      '/api/land-report/project-list';
  static const String landReportTypeListPath = '/api/land-report/type-list';
  static const String landReportSubCategoryListPath =
      '/api/land-report/sub-category-list';
  static const String landReportGeneratePath = '/api/land-report/generate';

  /// Reports → Utility / Utility Shifting Report (formId 1317 / 1401).
  /// One GET loads Project, Execution Agency, Impacted Contract, and HOD lists.
  /// TODO(utility-report): add generate/download path when backend provides it.
  static const String utilityReportFiltersPath = '/utility-report';

  static const String ncrObservationsPath = '/api/quality/ncr-observations';

  static String ncrObservationDetailPath(int id) =>
      '/api/quality/ncr-observations/$id';

  static String ncrObservationAttachmentsPath(int id) =>
      '/api/quality/ncr-observations/$id/attachments';

  static String ncrObservationVerifyPath(int id) =>
      '/api/quality/ncr-observations/$id/verify';

  static const String rfiMenuAccessPath = '/rfi/menu-access';
  static const String materialRfiListPath = '/rfi/api/materialRfi/list';
  static const String workRfiListPath = '/rfi/api/workRfi/list';
  static const String rfiCategoryViewOnlyPath = '/rfi/api/category-view-only';
  static const String rfiCanCreatePath = '/rfi/api/can-create';

  /// DELETE with body `{"id": 101, "description": "<reason>"}`. Soft delete:
  /// the server replies "RFI marked as deleted successfully!".
  static const String rfiDeletePath = '/rfi/delete';

  /// POST (no body). Closes an RFI; server replies "RFI closed successfully".
  static String rfiClosePath(int id) => '/rfi/close/rfi/$id';

  /// POST (no body). Reopens a closed RFI (`INSPECTION_DONE`).
  static String rfiReopenPath(int id) => '/rfi/reopen/$id';

  /// GET → `{ "canReopen": true|false }` — gates Reopen on the RFI log.
  static const String rfiReopenAccessPath = '/rfi/reopen-access';

  /// GET `?rfiCategory=&contractId=` → people for Change Executive.
  static const String rfiEngineerNamesPath = '/rfi/engineer-names';

  /// POST JSON: rfi_Id, clientUserId, assignedPersonClient, clientDepartment.
  static const String rfiAssignClientPersonPath = '/rfi/assign-client-person';

  static const String workRfiCreatePath = '/rfi/api/workRfi/create';
  static const String materialRfiCreatePath = '/rfi/api/materialRfi/create';
  static const String materialRfiProjectsPath = '/rfi/api/projects';
  static const String materialRfiContractsPath = '/rfi/api/contracts';
  static const String materialRfiInspectionItemsPath =
      '/rfi/api/inspectionItems';
  static const String materialRfiInspectionTypesPath =
      '/rfi/api/inspectionTypes';
  static const String materialRfiMaterialsByItemPath =
      '/rfi/api/materialsByItem';
  static const String materialRfiRepresentativesPath =
      '/rfi/api/material-representatives';
  static const String materialRfiDescriptionsPath =
      '/rfi/api/rfi-descriptions-by-category';
  static const String materialRfiEnclosuresPath = '/rfi/api/enclosures';
  static String materialRfiPath(int id) => '/rfi/api/materialRfi/$id';
  static const String qualityRfiListPath = '/rfi/api/quality-safety/list';
  static const String qualityRfiCreatePath = '/rfi/api/qualityRfi/create';
  static String qualityRfiPath(int id) => '/rfi/api/qualityRfi/$id';
  static const String qualitySafetyRepresentativesPath =
      '/rfi/api/quality-safety-representatives';
  static const String newActivitiesUpdatePath = '/newActivitiesUpdate';
  static const String contractListForProjectPath = '/getContractListForProject';

  /// Update Forms → Structure P6 Updates.
  static const String p6NewDataMasterPath = '/p6-new-data-new';
  static const String p6HistoryListPath = '/ajax/getP6NewActivityData';
  static const String p6HistoryContractsFilterPath =
      '/ajax/getContractsListFilterInP6New';
  static const String p6HistoryUploadTypesFilterPath =
      '/ajax/getUploadTypesFilterInP6New';
  static const String p6HistoryStatusFilterPath =
      '/ajax/getStatusListFilterInP6New';
  static const String p6ContractsForProjectPath =
      '/ajax/getContractListInP6New';

  static const String p6UploadBaselinePath = '/upload-p6-new-data';
  static const String p6UploadRevisedBaselinePath =
      '/revised-p6-new-activities';
  static const String p6UploadUpdatePath = '/update-p6-new-activities';

  static const String structureTypesInActivitiesPath =
      '/ajax/getStructureTypesInActivitiesUpdate';
  static const String activitiesUpdateStructuresPath =
      '/ajax/getNewActivitiesUpdateStructures';

  /// Update Forms → Execution & Monitoring → Activity Register.
  static const String activityRegisterPermissionsPath =
      '/api/activity-register/permissions';
  static const String activityRegisterContractsPath =
      '/api/activity-register/contracts';
  static const String activityRegisterActivitiesPath =
      '/api/activity-register/activities';
  static const String activityRegisterUnitsPath =
      '/api/activity-register/units';

  static String activityRegisterActivityPath(int id) =>
      '/api/activity-register/activities/$id';

  static String activityRegisterActivityRfisPath(int id) =>
      '/api/activity-register/activities/$id/rfis';

  static String activityRegisterActivityRevisionsPath(int id) =>
      '/api/activity-register/activities/$id/revisions';

  static String activityRegisterDeletePath(int id) =>
      '/api/activity-register/activities/$id/delete';

  static String activityRegisterClearableRfisPath(int id) =>
      '/api/activity-register/activities/$id/clearable-rfis';

  static String activityRegisterClearActualsPath(int id) =>
      '/api/activity-register/activities/$id/clear-actuals';

  /// Legacy ajax POST used by older Work RFI / Quality lookups.
  static const String activitiesUpdateComponentsPath =
      '/ajax/getNewActivitiesUpdateComponentsList';

  /// Web Create Works RFI: GET with contractId, structureTypeId, structureId.
  static const String workRfiComponentsListPath =
      '/getNewActivitiesUpdateComponentsList';

  /// Temporary Elements source until the web Elements URL is confirmed.
  /// Prefer namespaced fetchElements adapter over calling this from UI.
  static const String activitiesUpdateComponentIdsPath =
      '/ajax/getNewActivitiesUpdateComponentIdsList';

  /// Legacy single-pair activities lookup.
  static const String activitiesUpdateActivitiesPath =
      '/ajax/getNewActivitiesUpdateActivitiesList';

  /// Web Create Works RFI: POST with componentElementSelections (plural Lists).
  static const String workRfiActivitiesListsPath =
      '/getNewActivitiesUpdateActivitiesLists';
  static const String rfiTypeDescriptionsPath = '/rfi/rfi-type-descriptions';

  /// GET `?contractId=P01EN01` → `[{userId, userName}]`, the contractor
  /// representatives for that contract (same call as the web form).
  static const String workRepresentativesPath = '/rfi/api/work-representatives';
  static const String workRfiEnclosuresPath = '/rfi/api/enclosures';

  static String workRfiPath(int id) => '/rfi/api/workRfi/$id';
  static const String rfiFilterCategoryPath = '/rfi/filter-rfi-category';
  static const String rfiFilterProjectPath = '/rfi/filter-project';
  static const String rfiFilterContractPath = '/rfi/filter-contract';
  static const String rfiFilterStructureTypePath = '/rfi/filter-structure-type';
  static const String rfiFilterStructurePath = '/rfi/filter-structure';
  static const String rfiFilterItemPath = '/rfi/filter-item';
  static const String rfiFilterMaterialPath = '/rfi/filter-material';
  static const String rfiFilterQualitySafetyPath = '/rfi/filter-quality-safety';
  static const String rfiDetailsPath = '/rfi/rfi-details';
  static String rfiDetailsByIdPath(int id) => '/rfi/rfi-details/$id';
  static const String rfiInspectionAccessPath = '/inspection-access';
  static const String checkUserSignaturePath = '/api/checkUserSignature';
  static const String rfiSaveDraftPath = '/rfi/saveDraft';
  static const String rfiUploadSiteImagePath =
      '/rfi/inspection/uploadSiteImage';
  static const String rfiUploadEnclosurePath = '/rfi/upload';
  static const String rfiSaveChecklistPath = '/rfi/saveChecklist';
  static const String rfiChecklistItemsPath =
      '/api/v1/enclouser/checklist-items';
  static const String rfiFinalSubmitPath = '/rfi/finalSubmit';
  static const String rfiDeleteSiteImagePath = '/rfi/delete-site-img';
  static const String rfiDeleteEnclosurePath = '/rfi/enclosure/files';

  /// POST multipart: rfiId, description, file.
  static const String rfiUploadAttachmentPath = '/rfi/upload-attachment';

  /// GET `?contractId=&rfiCategory=&rfiId=` → validators for Send for Validation.
  static const String rfiValidatorsListPath =
      '/api/validation/get-validators-list';

  /// POST `/api/validation/send-for-validation/{id}?sentToUserId=&sentToUserName=&validationType=`
  static String rfiSendForValidationPath(int id) =>
      '/api/validation/send-for-validation/$id';

  /// GET `?filepath=<server path>` → file bytes (enclosure View/Download).
  static const String rfiDownloadPrevPath = '/rfi/DownloadPrev';

  /// Inspection submit (contractor): upload the generated PDF, then stamp it.
  static const String rfiUploadPdfContractorPath = '/rfi/uploadPdfContractor';
  static const String rfiStampPdfFromXmlPath = '/rfi/stampPdfFromXml';

  /// Inspection submit (engineer). The doubled `/rfi/rfi/` is the web's path.
  static const String rfiUploadPdfEngineerPath = '/rfi/rfi/uploadPdf/Engg';
  static const String rfiStampEnggPdfFromXmlPath = '/rfi/stampEnggPdfFromXml';

  /// GET `?filepath=` → file bytes; the web uses it for site images and
  /// stored PDFs when building the inspection PDF.
  static const String validationPreviewFilesPath =
      '/api/validation/previewFiles';
  static const String rfiBulkSubmitNoRfiRequiredPath =
      '/rfi/bulkSubmitNoRfiRequired';
  static const String rfiLogListPath = '/api/rfiLog/getAllRfiLogDetails';
  static const String rfiLogReportPath = '/api/rfiLog/getRfiReportDetails';
  static const String rfiLogPreviewFilesPath = '/api/rfiLog/previewFiles';
  static const String rfiLogPdfDownloadPath = '/api/rfiLog/pdf/download';

  /// GET → `{ "validator": true|false }` — gates Approve/Reject/Rectify.
  static const String validationAccessPath =
      '/api/validation/getValidationAccess';
  static const String validationFilterCategoryPath =
      '/api/validation/filter-rfi-category';
  static const String validationFilterProjectPath =
      '/api/validation/filter-project';
  static const String validationFilterContractPath =
      '/api/validation/filter-contract';
  static const String validationListPath = '/api/validation/getRfiValidations';
  static const String validationValidatePath = '/api/validation/validate';

  /// GET `?validationId=` — RFI header + existing validation site images/files.
  static const String validationGetDetailsPath = '/api/validation/get-details';

  /// POST multipart: `validationId`, `rfiId`, repeated `files`.
  static const String validationUploadSiteImgPath =
      '/api/validation/upload-site-img';

  /// POST multipart: `validationId`, `rfiId`, repeated `files`, `description`.
  static const String validationUploadFilePath = '/api/validation/upload-file';

  /// GET `?id=` → site image bytes.
  static const String validationViewSiteImagePath =
      '/api/validation/view-site-image';

  /// GET `?id=` → supporting file bytes.
  static const String validationViewFilePath = '/api/validation/view-file';

  /// DELETE `?id=`
  static const String validationSiteImgDeletePath =
      '/api/validation/site-img-delete';

  /// DELETE `?id=`
  static const String validationFileDeletePath = '/api/validation/file-delete';

  static const String getRfiReportDetail = '/api/validation/getRfiReportDetail';

  /// GET `/api/validation/getRfiReportDetail/{longRfiId}/{validationId}` —
  /// validation preview + PDF for the selected validation row.
  static String getRfiReportDetailPath(String longRfiId, String validationId) {
    final String id = longRfiId.trim();
    final String validation = validationId.trim();
    return '$getRfiReportDetail/${Uri.encodeComponent(id)}/${Uri.encodeComponent(validation)}';
  }

  /// GET `?fileName=&dir=attachment` — attached documents for RFI report preview.
  static const String rfiLogAttachmentFilePath =
      '/api/rfiLog/previewFiles/file';

  static const String rfiInspectionCountPath = '/rfi/inspection-count';
  static const String rfiStatusCountsPath = '/rfi/status-counts';

  /// GET → `engineer`, `hasValidationPageAccess`, `cardAccess` for RFI Home.
  static const String rfiHomeAccessPath = '/rfi/home-access';
  static const String rfiProjectNamesPath = '/rfi/projectNames';
  static const String rfiContractNamesPath = '/rfi/contractNames';

  /// Assign Executive form (web parity).
  static const String rfiAssignExecutiveProjectsPath =
      '/rfi/assign-executive/projects';
  static const String rfiAssignExecutiveContractsPath =
      '/rfi/assign-executive/contracts';
  static const String rfiAssignExecutiveStructureTypesPath =
      '/rfi/assign-executive/structureType';
  static const String rfiAssignExecutiveStructuresPath =
      '/rfi/assign-executive/structure';
  static const String rfiAssignExecutiveExecutivesPath =
      '/rfi/getExecutivesList';
  static const String rfiAssignExecutiveSubmitPath = '/rfi/assign-executive';
  static const String rfiLayerRangePath =
      '/rfi/api/ajax/getLayerRangeForStructureType';
  static const String rfiAssignedExecutiveLogsPath =
      '/rfi/getAssinedExecutiveLogs';

  static String rfiAssignExecutiveDeletePath(int id) =>
      '/rfi/assignExecutive/delete/$id';

  static const String rfiEnclosureListPath = '/api/v1/enclouser/enclosure_list';
  static const String rfiEnclosureNamesPath = '/api/v1/enclouser/names';
  static const String rfiEnclosureByActionPath = '/api/v1/enclouser/by-action';
  static const String rfiEnclosureSubmitPath = '/api/v1/enclouser/submit';
  static const String rfiDescriptionsPath = '/rfi/get-descriptions';
  static const String rfiDescriptionSavePath = '/rfi/description-save';

  static String rfiEnclosureChecklistPath(int id) =>
      '/api/v1/enclouser/get/$id';

  static String rfiEnclosureUpdatePath(int id) =>
      '/api/v1/enclouser/updateEnclosureName/$id';

  static String rfiEnclosureDeletePath(int id) =>
      '/api/v1/enclouser/deleteEncloserName/$id';

  static String rfiChecklistDescriptionsPath(int enclosureId) =>
      '/api/v1/enclouser/addChecklistDescriptions/$enclosureId';

  static String rfiChecklistUpdatePath(int id) =>
      '/api/v1/enclouser/update/$id';

  static String rfiChecklistDeletePath(int id) =>
      '/api/v1/enclouser/delete/$id';

  static String rfiDescriptionUpdatePath(int id) =>
      '/rfi/description-update/$id';

  static String rfiDescriptionDeletePath(int id) =>
      '/rfi/delete-rfi-description/$id';

  /// SWR backend: `@RequestMapping("/swr/device-tokens")`.
  static const String deviceTokenRegisterPath = '/swr/device-tokens/register';
  static const String deviceTokenDeactivatePath =
      '/swr/device-tokens/deactivate';

  static const String rdsoCategoriesPath = '/api/rdso/categories';
  static const String rdsoDrawingsRegisterPath = '/api/rdso/drawings/register';
  static const String rdsoDrawingsSearchPath = '/api/rdso/drawings/search';

  static String rdsoFileViewPath(String fileId) =>
      '/api/rdso/files/$fileId/view';

  static String rdsoFileDownloadPath(String fileId) =>
      '/api/rdso/files/$fileId/download';

  static String rdsoCategorySubheadsPath(String categoryId) =>
      '/api/rdso/categories/$categoryId/subheads';

  static String rdsoSubheadDrawingsPath(String subheadId) =>
      '/api/rdso/subheads/$subheadId/drawings';

  static String rdsoDrawingFilesPath(String drawingId) =>
      '/api/rdso/drawings/$drawingId/files';

  static String rdsoDrawingPostsPath(String drawingId) =>
      '/api/rdso/drawings/$drawingId/posts';

  static const String rdsoPostsPath = '/api/rdso/posts';

  static String rdsoFileSendMailPath(String fileId) =>
      '/api/rdso/files/$fileId/send-mail';

  static const String rdsoCrawlRunsPath = '/api/rdso/admin/crawl/runs';

  static String rdsoCrawlRunLogsPath(String runId) =>
      '/api/rdso/admin/crawl/runs/$runId/logs';

  static String rdsoCrawlRunCancelPath(String runId) =>
      '/api/rdso/admin/crawl/runs/$runId/cancel';

  static const String rdsoCrawlStartPath = '/api/rdso/admin/crawl';

  /// Codes & Manuals reference library.
  static const String codesManualsPath = '/api/codes-manuals';
  static const String codesManualsUploadPath = '/api/codes-manuals/upload';

  static String codesManualsViewPath(String id) =>
      '/api/codes-manuals/${Uri.encodeComponent(id.trim())}/view';

  static String codesManualsDownloadPath(String id) =>
      '/api/codes-manuals/${Uri.encodeComponent(id.trim())}/download';

  static const String mailInboxPath = '/api/mail/inbox';
  static const String mailDraftsPath = '/api/mail/drafts';
  static const String mailSentPath = '/api/mail/sent';
  static const String mailTrashPath = '/api/mail/trash';
  static const String mailStarredPath = '/api/mail/starred';
  static const String mailDashboardPath = '/api/mail/dashboard';
  static const String mailLabelsPath = '/api/labels';
  static const String mailRecipientsSearchPath = '/api/mail/recipients/search';
  static const String mailRecipientsByContractPath =
      '/api/mail/recipients/by-contract';
  static const String mailGenerateReferencePath =
      '/api/mail/generate-reference';
  static const String mailDraftPath = '/api/mail/draft';

  /// Update an existing draft: `PUT /api/mail/draft/{id}`.
  static String mailDraftUpdatePath(int draftId) => '/api/mail/draft/$draftId';

  /// Send a new mail (no draft): `POST /api/mail/send`.
  static const String mailSendPath = '/api/mail/send';

  /// Send a previously saved draft: `POST /api/mail/draft/{id}/send`.
  static String mailDraftSendPath(int draftId) =>
      '/api/mail/draft/$draftId/send';
  static const String documentsRepositoryPath = '/api/documents/repository';

  static String mailLabelMailsPath(String labelName) =>
      '/api/labels/label/${Uri.encodeComponent(labelName.trim())}';

  static String mailStarPath(int mailId) => '/api/mail/$mailId/star';

  static String mailTrashActionPath(int mailId) => '/api/mail/$mailId/trash';

  static String mailRestorePath(int mailId) => '/api/mail/$mailId/restore';

  static String mailPermanentDeletePath(int mailId) =>
      '/api/mail/$mailId/permanent';

  /// Mark a mail as read for a user: `PUT /api/mail/{mailId}/read/{userId}`.
  static String mailReadPath(int mailId, String userId) =>
      '/api/mail/$mailId/read/${Uri.encodeComponent(userId.trim())}';

  /// Thread messages for preview: `GET /api/mail/{mailId}/thread`.
  static String mailThreadPath(int mailId) => '/api/mail/$mailId/thread';

  /// Single mail detail (attachments, recipient names): `GET /api/mail/{mailId}`.
  static String mailDetailPath(int mailId) => '/api/mail/$mailId';

  /// Mail attachment bytes for preview: `GET /api/mail/attachment/{attachmentId}`.
  static String mailAttachmentPath(int attachmentId) =>
      '/api/mail/attachment/$attachmentId';

  /// Mail attachment download: `GET /api/mail/attachment/{attachmentId}/download`.
  static String mailAttachmentDownloadPath(int attachmentId) =>
      '/api/mail/attachment/$attachmentId/download';

  static String documentsRepositoryFolderPath(int folderId) =>
      '/api/documents/repository/folder/$folderId';

  /// Mail-linked repository attachments: `GET .../mail/incoming|outgoing`.
  static String documentsRepositoryMailPath(String direction) =>
      '/api/documents/repository/mail/${Uri.encodeComponent(direction.trim())}';

  static const String documentsRepositoryCreateFolderPath =
      '/api/documents/repository/folder';

  static const String documentsRepositoryUploadPath =
      '/api/documents/repository/upload';

  static String documentsRepositoryRenamePath(int id) =>
      '/api/documents/repository/$id/rename';

  static String documentsRepositoryDownloadPath(int id) =>
      '/api/documents/repository/$id/download';

  static String documentsRepositoryDeletePath(int id) =>
      '/api/documents/repository/$id';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 45);
}

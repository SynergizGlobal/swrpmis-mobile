import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_constants.dart';
import 'package:swr_pmis_mobile/src/features/issues/data/datasources/issue_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_form.dart';

void main() {
  test(
    'issue detail parses nulls, numeric ids, nested lists, and verification',
    () {
      final IssueDetail detail = parseIssueDetail(<String, dynamic>{
        'issue_id': 44,
        'project_id_fk': null,
        'project_name': 'Tumkur - Davangere',
        'contract_id_fk': 'P01EN01',
        'contract_short_name': 'EPC-01',
        'title': 'Leak at pier',
        'description': null,
        'date': '2026-01-02',
        'assigned_date': '15-08-26',
        'resolved_date': '20/08/2026',
        'escalation_date': '18-08-2026',
        'impacted_chainage_from': '12.50',
        'impacted_chainage_to': '13.10',
        'location': null,
        'priority_fk': 3,
        'category_fk': 'Civil',
        'status_fk': null,
        'status': 'To Be Verified',
        'existing_status_fk': 'Assigned',
        'reported_by': 'Ada',
        'reported_by_user_id': 15,
        'responsible_person': null,
        'responsible_person_user_id': 'PMIS_SU_014',
        'department_fk': 'CON',
        'zonal_railway_fk': 7,
        'other_organization': 'State PWD',
        'other_org_resposible_person_name': 'Ravi',
        'other_org_resposible_person_designation': 'EE',
        'structure': 'Bridge 1',
        'component': 'Pier',
        'corrective_measure': 'Inspected',
        'escalated_to': null,
        'escalated_to_user_id': 'PMIS_SU_020',
        'remarks': '',
        'hod_user_id_fk': 'PMIS_SU_001',
        'readonlyForm': true,
        'can_verify': 1,
        'verified_by': 'PMIS_DY_01',
        'verified_by_name': 'DyCE Hubli',
        'verified_date': '21-08-2026',
        'verification_remarks': 'Check drainage',
        'issueStructureTypesList': <dynamic>['Major Bridge', 'ROB'],
        'issueStructuresList': <dynamic>[
          <String, dynamic>{'structure_id': 'STR_1', 'structure': 'Bridge 1'},
        ],
        'issueComponentsList': <dynamic>[
          <String, dynamic>{
            'structure_id': 'STR_1',
            'structure': 'Bridge 1',
            'component': 'Pier',
          },
        ],
        'issueFilesList': <dynamic>[
          <String, dynamic>{
            'issue_file_id': 91,
            'file_name': 'photo.jpg',
            'issue_file_type_fk': 'Photo',
          },
        ],
        'latitude': '12.97',
        'longitude': null,
      });

      expect(detail.issueId, '44');
      expect(detail.projectIdFk, isEmpty);
      expect(detail.projectName, 'Tumkur - Davangere');
      expect(detail.contractIdFk, 'P01EN01');
      expect(detail.contractShortName, 'EPC-01');
      expect(detail.title, 'Leak at pier');
      expect(detail.description, isEmpty);
      expect(detail.date, '2026-01-02');
      expect(detail.assignedDate, '15-08-26');
      expect(detail.resolvedDate, '20/08/2026');
      expect(detail.escalationDate, '18-08-2026');
      expect(detail.impactedChainageFrom, '12.50');
      expect(detail.impactedChainageTo, '13.10');
      expect(detail.location, isEmpty);
      expect(detail.priorityFk, '3');
      expect(detail.categoryFk, 'Civil');
      expect(detail.statusFk, 'To Be Verified');
      expect(detail.existingStatusFk, 'Assigned');
      expect(detail.reportedBy, 'Ada');
      expect(detail.reportedByUserId, '15');
      expect(detail.responsiblePerson, isEmpty);
      expect(detail.responsiblePersonUserId, 'PMIS_SU_014');
      expect(detail.departmentFk, 'CON');
      expect(detail.zonalRailwayFk, '7');
      expect(detail.otherOrganization, 'State PWD');
      expect(detail.otherOrgResponsiblePersonName, 'Ravi');
      expect(detail.otherOrgResponsiblePersonDesignation, 'EE');
      expect(detail.structure, 'Bridge 1');
      expect(detail.component, 'Pier');
      expect(detail.correctiveMeasure, 'Inspected');
      expect(detail.escalatedTo, isEmpty);
      expect(detail.escalatedToUserId, 'PMIS_SU_020');
      expect(detail.remarks, isEmpty);
      expect(detail.hodUserId, 'PMIS_SU_001');
      expect(detail.readonlyForm, isTrue);
      expect(detail.canVerify, isTrue);
      expect(detail.verifiedBy, 'PMIS_DY_01');
      expect(detail.verifiedByName, 'DyCE Hubli');
      expect(detail.verifiedDate, '21-08-2026');
      expect(detail.verificationRemarks, 'Check drainage');
      expect(detail.structureTypes, <String>['Major Bridge', 'ROB']);
      expect(detail.structures.single.structureId, 'STR_1');
      expect(detail.structures.single.structure, 'Bridge 1');
      expect(detail.components.single.label, 'Bridge 1 - Pier');
      expect(detail.components.single.toPayloadJson(), <String, String>{
        'structure_id': 'STR_1',
        'component': 'Pier',
      });
      expect(detail.files.single.issueFileId, '91');
      expect(detail.files.single.fileName, 'photo.jpg');
      expect(detail.files.single.issueFileTypeFk, 'Photo');
      expect(detail.additional['latitude'], '12.97');
      expect(detail.additional.containsKey('longitude'), isFalse);
    },
  );

  test('issue detail reads the first populated record in a wrapper', () {
    final IssueDetail detail = parseIssueDetail(<String, dynamic>{
      'data': <dynamic>[
        <String, dynamic>{'issue_id': null, 'title': 'skip'},
        <String, dynamic>{
          'issue_id': '9',
          'title': null,
          'short_description': 'Blocked drain',
          'contract_id_fk': 100,
        },
      ],
    });

    expect(detail.issueId, '9');
    expect(detail.title, 'Blocked drain');
    expect(detail.contractIdFk, '100');
    expect(parseIssueDetail(null).issueId, isEmpty);
    expect(parseIssueDetail(null).title, isEmpty);
  });

  test('form master parses catalogs, actionTakens, and keeps extra lists', () {
    final IssueFormMaster master = parseIssueFormMaster(<String, dynamic>{
      'projectsList': <dynamic>[
        <String, dynamic>{'project_id_fk': 12, 'project_name': 'Hubli'},
        <String, dynamic>{'project_id_fk': null, 'project_name': null},
        <String, dynamic>{'project_id_fk': '12', 'project_name': 'duplicate'},
      ],
      'contractsList': <dynamic>[
        <String, dynamic>{
          'contract_id_fk': 'P01EN01',
          'contract_short_name': 'Tumkur',
          'contract_name': 'EPC Tumkur',
          'project_id_fk': 12,
          'contract_type_fk': 'EPC',
        },
        <String, dynamic>{
          'contract_id_fk': 'P02EN01',
          'contract_short_name': null,
          'contract_name': 'Davangere',
          'project_id_fk': '99',
        },
        <String, dynamic>{
          'contract_id_fk': null,
          'contract_short_name': 'missing',
          'project_id_fk': 12,
        },
      ],
      'issuesStatusList': <dynamic>[
        <String, dynamic>{'status': 'Open'},
        <String, dynamic>{'status': null},
        'Closed',
        'To Be Verified',
        'Rejected',
      ],
      'issuesPriorityList': <dynamic>[
        <String, dynamic>{'priority_fk': 3, 'priority': 'High'},
      ],
      'issuesCategoryList': <dynamic>[
        <String, dynamic>{'category_fk': 2, 'category': 'Civil'},
      ],
      'issueTitlesList': <dynamic>[
        <String, dynamic>{'short_description': 'Leak', 'category_fk': 2},
        <String, dynamic>{
          'short_description': 'Signal',
          'category_fk': 'Signal',
        },
      ],
      'departmentList': <dynamic>[
        <String, dynamic>{
          'department_fk': 'CON',
          'department_name': 'Contractor',
        },
      ],
      'railwayList': <dynamic>[
        <String, dynamic>{'railway_id': 7, 'railway_name': 'SWR'},
      ],
      'reportedByList': <dynamic>[
        <String, dynamic>{
          'reported_by_user_id': 15,
          'reported_by_designation': 'SSE',
        },
      ],
      'responsiblePersonList': <dynamic>[
        <String, dynamic>{
          'responsible_person': 'Ravi',
          'responsible_person_user_id': 'PMIS_SU_014',
          'responsible_person_designation': 'EE',
          'contract_id_fk': 'P01EN01',
        },
      ],
      'escalatedToList': <dynamic>[
        <String, dynamic>{
          'user_name': 'Meera',
          'escalated_to_user_id': 'PMIS_SU_020',
          'escalated_to_designation': 'DEN',
        },
      ],
      'otherOrganizations': <dynamic>[
        <String, dynamic>{'other_organization': 'State PWD'},
        'NHAI',
      ],
      'issueFileTypes': <dynamic>['Photo', null, ''],
      'structures': <dynamic>[
        <String, dynamic>{'structure': 'Bridge 1', 'contract_id_fk': 'P01EN01'},
        <String, dynamic>{'structure': 'Bridge 2', 'contract_id_fk': 'P02EN01'},
      ],
      'components': <dynamic>[
        <String, dynamic>{'component': 'Pier', 'structure': 'Bridge 1'},
        <String, dynamic>{'component': 'Deck', 'structure': 'Bridge 2'},
      ],
      'hodList': <dynamic>[
        <String, dynamic>{
          'hod_user_id_fk': 'PMIS_SU_001',
          'user_name': 'Raj',
          'designation': 'CE',
        },
      ],
      'actionTakens': <dynamic>[
        <String, dynamic>{
          'user_name': 'Aarav',
          'created_date': '15-08-2026',
          'action': 'IGNORED_ACTION_COL',
          'comment': 'Updated: Issue Status, Assigned Date',
        },
      ],
      'customNotes': <dynamic>['Alpha', null, ''],
    });

    expect(master.projects, hasLength(1));
    expect(master.projects.single.id, '12');
    expect(master.projects.single.label, 'Hubli');

    expect(master.contracts, hasLength(3));
    expect(master.contracts.first.label, 'Tumkur');
    expect(master.contracts.first.projectId, '12');
    expect(master.contracts.first.contractTypeFk, 'EPC');
    expect(master.contracts[1].label, 'Davangere');
    expect(master.contracts.last.id, 'missing');

    final List<IssueFormOption> forHubli = issueContractsForProject(
      master.contracts,
      '12',
    );
    expect(
      forHubli.map((IssueFormOption option) => option.id).toList(),
      <String>['P01EN01', 'missing'],
    );
    expect(issueContractsForProject(master.contracts, ''), isEmpty);
    expect(
      issueContractsForProject(master.contracts, '99').single.id,
      'P02EN01',
    );

    expect(
      master.statuses.map((IssueFormOption option) => option.id).toList(),
      <String>['Open', 'Closed', 'To Be Verified', 'Rejected'],
    );
    expect(
      filterEditableIssueStatuses(
        master.statuses,
      ).map((IssueFormOption o) => o.id).toList(),
      <String>['Open', 'Closed'],
    );
    expect(isIssueSystemStatus('To Be Verified'), isTrue);
    expect(isIssueSystemStatus('rejected'), isTrue);
    expect(isIssueSystemStatus('Assigned'), isFalse);

    expect(master.priorities.single.id, '3');
    expect(master.priorities.single.label, 'High');
    expect(master.categories.single.id, '2');
    expect(master.categories.single.label, 'Civil');

    expect(
      issueTitlesForCategory(
        master.titles,
        categoryId: '2',
        categoryLabel: 'Civil',
      ).single.label,
      'Leak',
    );
    expect(
      issueTitlesForCategory(master.titles, categoryId: '', categoryLabel: ''),
      isEmpty,
    );

    expect(master.departments.single.label, 'Contractor');
    expect(master.railways.single.id, '7');
    expect(master.railways.single.label, 'SWR');
    expect(master.reportedBy.single.id, '15');
    expect(master.reportedBy.single.label, 'SSE');
    expect(master.responsiblePersons.single.id, 'PMIS_SU_014');
    expect(master.responsiblePersons.single.label, 'Ravi - EE');
    expect(
      issuePeopleForContract(master.responsiblePersons, 'P01EN01').single.id,
      'PMIS_SU_014',
    );
    expect(
      issuePeopleForContract(master.responsiblePersons, 'P02EN01'),
      isEmpty,
    );
    expect(master.escalatedTo.single.label, 'Meera - DEN');
    expect(
      master.otherOrganizations
          .map((IssueFormOption option) => option.id)
          .toList(),
      <String>['State PWD', 'NHAI'],
    );
    expect(
      master.fileTypes.map((IssueFormOption option) => option.label).toList(),
      <String>['Photo'],
    );

    expect(
      issueStructuresForContract(master.structures, 'P01EN01').single.label,
      'Bridge 1',
    );
    expect(issueStructuresForContract(master.structures, ''), isEmpty);
    expect(
      issueComponentsFor(
        master.components,
        contractId: 'P01EN01',
        structureId: 'Bridge 1',
      ).single.label,
      'Pier',
    );
    expect(
      issueComponentsFor(
        master.components,
        contractId: 'P01EN01',
        structureId: '',
      ),
      isEmpty,
    );

    expect(master.hods.single.id, 'PMIS_SU_001');
    expect(master.hods.single.label, 'Raj - CE');
    expect(master.actionTakens.single.userName, 'Aarav');
    expect(master.actionTakens.single.createdDate, '15-08-2026');
    expect(
      master.actionTakens.single.comment,
      'Updated: Issue Status, Assigned Date',
    );
    expect(master.extras['customNotes']?.single.label, 'Alpha');
    expect(master.extras.containsKey('hodList'), isFalse);
  });

  test('unlinked structures appear only after a contract is chosen', () {
    const List<IssueFormOption> structures = <IssueFormOption>[
      IssueFormOption(id: 'Yard', label: 'Yard'),
    ];

    expect(issueStructuresForContract(structures, ''), isEmpty);
    expect(issueStructuresForContract(structures, 'P01EN01').single.id, 'Yard');
  });

  test('formatIssueReportedBy matches web trailing dash behavior', () {
    expect(
      formatIssueReportedBy(userName: 'nihal', designation: ''),
      'nihal -',
    );
    expect(
      formatIssueReportedBy(userName: 'nihal', designation: 'SSE'),
      'nihal - SSE',
    );
    expect(formatIssueReportedBy(userName: '', designation: 'SSE'), 'SSE');
  });

  test('date parsing and formatting handles all server formats', () {
    expect(parseIssueApiDate('2026-08-14'), DateTime(2026, 8, 14));
    expect(parseIssueApiDate('14-08-2026'), DateTime(2026, 8, 14));
    expect(parseIssueApiDate('14/08/2026'), DateTime(2026, 8, 14));
    expect(parseIssueApiDate('14-Aug-26'), DateTime(2026, 8, 14));
    expect(parseIssueApiDate(''), isNull);

    expect(formatIssueApiDate(DateTime(2026, 8, 14)), '2026-08-14');
    expect(formatIssueApiDate(null), '');
    expect(formatIssueDisplayDate(DateTime(2026, 8, 14)), '14-08-2026');
  });

  test(
    'cascade parsers parse contracts, structures, components, categories, titles',
    () {
      final List<IssueFormOption> contracts = parseIssueFormContractsList(
        <dynamic>[
          <String, dynamic>{
            'contract_id_fk': 'C1',
            'contract_short_name': 'SWR-01',
            'contract_type_fk': 'EPC',
          },
        ],
      );
      expect(contracts.single.id, 'C1');
      expect(contracts.single.contractTypeFk, 'EPC');

      expect(
        parseIssueStructureTypesList(<dynamic>[
          <String, dynamic>{'structure_type_fk': 'ROB'},
          'Major Bridge',
        ]),
        <String>['ROB', 'Major Bridge'],
      );

      final List<IssueStructureItem> structs = parseIssueStructuresList(
        <dynamic>[
          <String, dynamic>{'structure_id': 'S1', 'structure': 'ROB 42'},
        ],
      );
      expect(structs.single.structureId, 'S1');
      expect(structs.single.displayLabel, 'ROB 42');

      final List<IssueComponentItem> comps = parseIssueComponentsList(<dynamic>[
        <String, dynamic>{
          'structure_id': 'S1',
          'structure': 'ROB 42',
          'component': 'Abutment',
        },
      ]);
      expect(comps.single.label, 'ROB 42 - Abutment');

      final List<IssueFormOption> cats = parseIssueCategoriesList(<dynamic>[
        <String, dynamic>{'category': 'Track', 'issues_related_to': 'Civil'},
      ]);
      expect(cats.single.id, 'Track');
      expect(cats.single.issuesRelatedTo, 'Civil');

      final List<IssueFormOption> titles = parseIssueTitlesList(<dynamic>[
        <String, dynamic>{'short_description': 'Water logging'},
      ]);
      expect(titles.single.id, 'Water logging');
    },
  );

  test('parseIssueMutationMessage handles JSON, plain true/text, and errors', () {
    expect(
      parseIssueMutationMessage(
        '{"success":"Issue Assigned successfully"}',
        fallback: 'Saved.',
      ),
      'Issue Assigned successfully',
    );
    expect(
      parseIssueMutationMessage(
        '{"success":"Issue has been updated successfully"}',
        fallback: 'Saved.',
      ),
      'Issue has been updated successfully',
    );
    expect(
      parseIssueMutationMessage(
        '{"success":"Issue approved. It is now Raised."}',
        fallback: 'Issue approved. It is now Raised.',
      ),
      'Issue approved. It is now Raised.',
    );
    expect(
      parseIssueMutationMessage(
        '{"success":"Issue rejected. The person who raised it has been notified."}',
        fallback: 'Issue rejected. The person who raised it has been notified.',
      ),
      'Issue rejected. The person who raised it has been notified.',
    );
    expect(
      parseIssueMutationMessage('true', fallback: 'Issue added successfully.'),
      'Issue added successfully.',
    );
    expect(
      parseIssueMutationMessage(
        'Issue has been updated successfully',
        fallback: 'Saved.',
      ),
      'Issue has been updated successfully',
    );
    expect(
      () => parseIssueMutationMessage(
        '{"error":"Remarks required"}',
        fallback: 'Saved.',
      ),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          'Remarks required',
        ),
      ),
    );
    expect(
      () => parseIssueMutationMessage('false', fallback: 'Saved.'),
      throwsA(isA<StateError>()),
    );
  });

  test(
    'buildIssueMutationScalarFields matches live web update keys including empty strings',
    () {
      final Map<String, String> fields = buildIssueMutationScalarFields(
        issueId: '3',
        statusFk: 'Raised',
        contractIdFk: 'P01EN01',
        projectIdFk: 'P01',
        impactedChainageFrom: '31000.00',
        impactedChainageTo: '31150.00',
        categoryFk: 'Land Acquisition',
        title: 'Obstruction/Dispute from land owner post handover',
        priorityFk: 'High',
        description: 'Land owners stop the work.',
        correctiveMeasure: '',
        date: '',
        location: '31000 - 31150',
        otherOrganization: 'Construction Site Office',
        zonalRailwayFk: 'SWR',
        otherOrgResponsiblePersonName: '',
        otherOrgResponsiblePersonDesignation: '',
        reportedBy: 'koustav pal',
        assignedDate: '',
        resolvedDate: '',
        escalationDate: '',
      );

      expect(fields, <String, String>{
        'issue_id': '3',
        'status_fk': 'Raised',
        'contract_id_fk': 'P01EN01',
        'project_id_fk': 'P01',
        'impacted_chainage_from': '31000.00',
        'impacted_chainage_to': '31150.00',
        'category_fk': 'Land Acquisition',
        'title': 'Obstruction/Dispute from land owner post handover',
        'priority_fk': 'High',
        'description': 'Land owners stop the work.',
        'corrective_measure': '',
        'date': '',
        'location': '31000 - 31150',
        'other_organization': 'Construction Site Office',
        'zonal_railway_fk': 'SWR',
        'other_org_resposible_person_name': '',
        'other_org_resposible_person_designation': '',
        'reported_by': 'koustav pal',
        'assigned_date': '',
        'resolved_date': '',
        'escalation_date': '',
      });
      expect(fields.containsKey('responsible_person'), isFalse);
      expect(fields.containsKey('escalated_to'), isFalse);

      final Map<String, String> assigned = buildIssueMutationScalarFields(
        issueId: '3',
        statusFk: 'Assigned',
        contractIdFk: 'P01EN01',
        projectIdFk: 'P01',
        impactedChainageFrom: '',
        impactedChainageTo: '',
        categoryFk: 'Civil',
        title: 'Leak',
        priorityFk: 'High',
        description: '',
        correctiveMeasure: '',
        date: '',
        location: '',
        otherOrganization: 'Org',
        zonalRailwayFk: 'SWR',
        otherOrgResponsiblePersonName: '',
        otherOrgResponsiblePersonDesignation: '',
        reportedBy: 'Ada',
        assignedDate: '2026-03-08',
        resolvedDate: '',
        escalationDate: '',
        responsiblePerson: 'PMIS_SU_014',
        escalatedTo: '',
      );
      expect(assigned['responsible_person'], 'PMIS_SU_014');
      expect(assigned.containsKey('escalated_to'), isFalse);
    },
  );

  test(
    'issueFileUrl builds encoded attachment path with issueId and avoids double-encoding',
    () {
      expect(
        ApiConstants.issueFileUrl(
          'https://pmis-swrindianrailways.org/swrpmis_qa',
          '42',
          'Material_Receipt_KRC-RNFT-0001.pdf',
        ),
        'https://pmis-swrindianrailways.org/swrpmis_qa/ISSUE_FILES/42/Material_Receipt_KRC-RNFT-0001.pdf',
      );
      expect(
        ApiConstants.issueFileUrl(
          'https://pmis-swrindianrailways.org/swrpmis_qa/',
          '42',
          'Utility_Shifting_Template (1).xlsx',
        ),
        'https://pmis-swrindianrailways.org/swrpmis_qa/ISSUE_FILES/42/Utility_Shifting_Template%20(1).xlsx',
      );
      expect(
        ApiConstants.issueFileUrl(
          'https://pmis-swrindianrailways.org/swrpmis_qa',
          '42',
          'Utility_Shifting_Template%20(1).xlsx',
        ),
        'https://pmis-swrindianrailways.org/swrpmis_qa/ISSUE_FILES/42/Utility_Shifting_Template%20(1).xlsx',
      );
    },
  );

  test(
    'downloadAttachment tries configured baseUrl then prod fallback with issueId',
    () async {
      final List<String> requestedUrls = <String>[];
      final Dio dio = Dio(
        BaseOptions(baseUrl: 'https://qa.example.com/swrpmis_qa'),
      );
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest:
              (RequestOptions options, RequestInterceptorHandler handler) {
                requestedUrls.add(options.uri.toString());
                if (requestedUrls.length == 1) {
                  handler.reject(
                    DioException(
                      requestOptions: options,
                      response: Response<dynamic>(
                        requestOptions: options,
                        statusCode: 404,
                      ),
                      type: DioExceptionType.badResponse,
                    ),
                  );
                  return;
                }
                handler.resolve(
                  Response<List<int>>(
                    requestOptions: options,
                    statusCode: 200,
                    data: <int>[1, 2, 3, 4],
                  ),
                );
              },
        ),
      );
      final IssueRemoteDataSource ds = IssueRemoteDataSource(dio);
      final ({List<int> bytes, String fileName}) result = await ds
          .downloadAttachment(
            issueId: '42',
            fileName: 'Utility_Shifting_Template (1).xlsx',
          );

      expect(result.fileName, 'Utility_Shifting_Template (1).xlsx');
      expect(result.bytes, <int>[1, 2, 3, 4]);
      expect(requestedUrls, <String>[
        'https://qa.example.com/swrpmis_qa/ISSUE_FILES/42/Utility_Shifting_Template%20(1).xlsx',
        'https://pmis-swrindianrailways.org/swrpmis/ISSUE_FILES/42/Utility_Shifting_Template%20(1).xlsx',
      ]);
    },
  );

  test(
    'IssueRemoteDataSource addIssue FormData matches live web fields',
    () async {
      final List<RequestOptions> captured = <RequestOptions>[];
      final Dio dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest:
              (RequestOptions options, RequestInterceptorHandler handler) {
                captured.add(options);
                handler.resolve(
                  Response<dynamic>(
                    requestOptions: options,
                    statusCode: 200,
                    data: 'true',
                  ),
                );
              },
        ),
      );
      final IssueRemoteDataSource ds = IssueRemoteDataSource(dio);

      final String addMsg = await ds.addIssue(
        fields: buildIssueMutationScalarFields(
          contractIdFk: 'P01EN01',
          projectIdFk: 'P01',
          impactedChainageFrom: '10.0',
          impactedChainageTo: '11.0',
          categoryFk: 'Civil',
          title: 'Leak',
          priorityFk: 'High',
          description: 'Water seepage',
          correctiveMeasure: 'Seal joint',
          date: '2026-03-08',
          location: 'Pier 2',
          otherOrganization: '',
          zonalRailwayFk: 'SWR',
          otherOrgResponsiblePersonName: '',
          otherOrgResponsiblePersonDesignation: '',
          reportedBy: 'Ada Lovelace',
          assignedDate: '',
          resolvedDate: '',
          escalationDate: '',
        ),
        structureTypes: const <String>['ROB'],
        structureIds: const <String>['S1'],
        components: const <IssueComponentItem>[
          IssueComponentItem(structureId: 'S1', component: 'Pier'),
        ],
        attachments: const <IssueAttachmentUploadItem>[
          IssueAttachmentUploadItem(
            issueFileType: 'Photo',
            issueFileId: '',
            fileName: 'new.jpg',
            localPath: '',
          ),
        ],
      );
      expect(addMsg, 'Issue added successfully.');
      expect(captured, hasLength(1));
      expect(captured.single.path, ApiConstants.issueAddPath);
      final FormData addForm = captured.single.data as FormData;
      final Map<String, String> fields = Map<String, String>.fromEntries(
        addForm.fields,
      );
      expect(fields['contract_id_fk'], 'P01EN01');
      expect(fields['project_id_fk'], 'P01');
      expect(fields['zonal_railway_fk'], 'SWR');
      expect(fields['reported_by'], 'Ada Lovelace');
      expect(fields['assigned_date'], '');
      expect(fields['resolved_date'], '');
      expect(fields['escalation_date'], '');
      expect(fields.containsKey('status_fk'), isFalse);
      expect(fields.containsKey('responsible_person'), isFalse);
      expect(fields.containsKey('escalated_to'), isFalse);
      expect(fields['structure_types_json'], '["ROB"]');
      expect(fields['structure_ids_json'], '["S1"]');
      expect(
        fields['components_json'],
        '[{"structure_id":"S1","component":"Pier"}]',
      );
      expect(fields['files_json'], contains('"issue_file_id":""'));
      expect(fields['files_json'], contains('"issue_file_type":"Photo"'));
      expect(addForm.files.single.key, 'issueFiles');
      expect(addForm.files.single.value.filename, 'blob');
    },
  );

  test(
    'IssueRemoteDataSource updateIssue FormData matches live web fields and success JSON',
    () async {
      final List<RequestOptions> captured = <RequestOptions>[];
      final Dio dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest:
              (RequestOptions options, RequestInterceptorHandler handler) {
                captured.add(options);
                handler.resolve(
                  Response<dynamic>(
                    requestOptions: options,
                    statusCode: 200,
                    data: '{"success":"Issue has been updated successfully"}',
                  ),
                );
              },
        ),
      );
      final IssueRemoteDataSource ds = IssueRemoteDataSource(dio);

      final String updateMsg = await ds.updateIssue(
        fields: buildIssueMutationScalarFields(
          issueId: '3',
          statusFk: 'Raised',
          contractIdFk: 'P01EN01',
          projectIdFk: 'P01',
          impactedChainageFrom: '31000.00',
          impactedChainageTo: '31150.00',
          categoryFk: 'Land Acquisition',
          title: 'Obstruction/Dispute from land owner post handover',
          priorityFk: 'High',
          description: 'Land owners stop the work.',
          correctiveMeasure: '',
          date: '',
          location: '31000 - 31150',
          otherOrganization: 'Construction Site Office',
          zonalRailwayFk: 'SWR',
          otherOrgResponsiblePersonName: '',
          otherOrgResponsiblePersonDesignation: '',
          reportedBy: 'koustav pal',
          assignedDate: '',
          resolvedDate: '',
          escalationDate: '',
        ),
        structureTypes: const <String>['Earthwork'],
        structureIds: const <String>['167'],
        components: const <IssueComponentItem>[
          IssueComponentItem(
            structureId: '167',
            component: 'Earthwork Filling',
          ),
        ],
        attachments: const <IssueAttachmentUploadItem>[],
      );

      expect(updateMsg, 'Issue has been updated successfully');
      expect(captured, hasLength(1));
      expect(captured.single.path, ApiConstants.issueUpdatePath);
      expect(captured.single.contentType, 'multipart/form-data');
      expect(captured.single.responseType, ResponseType.plain);

      final FormData form = captured.single.data as FormData;
      final Map<String, String> fields = Map<String, String>.fromEntries(
        form.fields,
      );
      expect(fields['issue_id'], '3');
      expect(fields['status_fk'], 'Raised');
      expect(fields['contract_id_fk'], 'P01EN01');
      expect(fields['project_id_fk'], 'P01');
      expect(fields['zonal_railway_fk'], 'SWR');
      expect(fields['category_fk'], 'Land Acquisition');
      expect(
        fields['title'],
        'Obstruction/Dispute from land owner post handover',
      );
      expect(fields['priority_fk'], 'High');
      expect(fields['description'], 'Land owners stop the work.');
      expect(fields['corrective_measure'], '');
      expect(fields['date'], '');
      expect(fields['location'], '31000 - 31150');
      expect(fields['other_organization'], 'Construction Site Office');
      expect(fields['other_org_resposible_person_name'], '');
      expect(fields['other_org_resposible_person_designation'], '');
      expect(fields['reported_by'], 'koustav pal');
      expect(fields['assigned_date'], '');
      expect(fields['resolved_date'], '');
      expect(fields['escalation_date'], '');
      expect(fields['impacted_chainage_from'], '31000.00');
      expect(fields['impacted_chainage_to'], '31150.00');
      expect(fields.containsKey('responsible_person'), isFalse);
      expect(fields.containsKey('escalated_to'), isFalse);
      expect(fields['structure_types_json'], '["Earthwork"]');
      expect(fields['structure_ids_json'], '["167"]');
      expect(
        fields['components_json'],
        '[{"structure_id":"167","component":"Earthwork Filling"}]',
      );
      expect(fields['files_json'], '[]');
      expect(form.files, isEmpty);
    },
  );

  test(
    'IssueRemoteDataSource sends aligned files_json, empty blobs, and JSON verify',
    () async {
      final List<RequestOptions> captured = <RequestOptions>[];
      final Dio dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
            captured.add(options);
            String data = 'true';
            if (options.path == ApiConstants.issueVerifyPath) {
              final Object? body = options.data;
              final String action = body is Map
                  ? '${body['verify_action'] ?? ''}'.toLowerCase()
                  : '';
              data = action == 'reject'
                  ? '{"success":"Issue rejected. The person who raised it has been notified."}'
                  : '{"success":"Issue approved. It is now Raised."}';
            }
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: data,
              ),
            );
          },
        ),
      );
      final IssueRemoteDataSource ds = IssueRemoteDataSource(dio);

      final String updateMsg = await ds.updateIssue(
        fields: <String, String>{'issue_id': 'ISS_1', 'status_fk': 'Assigned'},
        structureTypes: const <String>['ROB'],
        structureIds: const <String>['S1'],
        components: const <IssueComponentItem>[
          IssueComponentItem(structureId: 'S1', component: 'Pier'),
        ],
        attachments: const <IssueAttachmentUploadItem>[
          IssueAttachmentUploadItem(
            issueFileType: 'Photo',
            issueFileId: '99',
            fileName: 'old.jpg',
          ),
        ],
      );
      expect(updateMsg, 'Issue has been updated successfully.');
      final FormData updateForm = captured.first.data as FormData;
      expect(
        updateForm.fields.any(
          (MapEntry<String, String> e) =>
              e.key == 'files_json' && e.value.contains('"issue_file_id":"99"'),
        ),
        isTrue,
      );
      expect(updateForm.files.single.key, 'issueFiles');
      expect(updateForm.files.single.value.filename, 'blob');

      final String verifyMsg = await ds.verifyIssue(
        issueId: '48',
        verifyAction: 'approve',
        verificationRemarks: 'testing',
      );
      expect(verifyMsg, 'Issue approved. It is now Raised.');
      final RequestOptions verifyOpts = captured[1];
      expect(verifyOpts.path, ApiConstants.issueVerifyPath);
      expect(verifyOpts.contentType, Headers.jsonContentType);
      expect(verifyOpts.responseType, ResponseType.plain);
      expect(verifyOpts.data, isA<Map<String, String>>());
      expect(verifyOpts.data as Map<String, String>, <String, String>{
        'issue_id': '48',
        'verify_action': 'approve',
        'verification_remarks': 'testing',
      });

      final String rejectMsg = await ds.verifyIssue(
        issueId: '31',
        verifyAction: 'reject',
        verificationRemarks: 'internal testing dev',
      );
      expect(
        rejectMsg,
        'Issue rejected. The person who raised it has been notified.',
      );
      expect(captured[2].data as Map<String, String>, <String, String>{
        'issue_id': '31',
        'verify_action': 'reject',
        'verification_remarks': 'internal testing dev',
      });
    },
  );
}

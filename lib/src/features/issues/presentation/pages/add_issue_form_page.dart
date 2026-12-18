import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_button_lottie.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/issues/data/datasources/issue_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/issues/domain/issue_form.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/pages/issues_page.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/providers/issue_form_provider.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/providers/issues_provider.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/widgets/issue_attachment_preview_dialog.dart';
import 'package:swr_pmis_mobile/src/features/issues/presentation/widgets/issue_multi_select_field.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_filter_option.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_filter_field.dart';

class AddIssueFormPage extends ConsumerStatefulWidget {
  const AddIssueFormPage({
    super.key,
    this.issueId = '',
    this.fromNotification = false,
  });

  final String issueId;
  final bool fromNotification;

  static const String routeName = 'add-issue-form';
  static const String routePath = '/module/issues/add';

  static String location({String issueId = '', bool fromNotification = false}) {
    final String id = issueId.trim();
    if (id.isEmpty && !fromNotification) {
      return routePath;
    }
    final Map<String, String> params = <String, String>{
      if (id.isNotEmpty) 'issueId': id,
      if (fromNotification) 'notify': '1',
    };
    return Uri(path: routePath, queryParameters: params).toString();
  }

  @override
  ConsumerState<AddIssueFormPage> createState() => _AddIssueFormPageState();
}

class _AddIssueFormPageState extends ConsumerState<AddIssueFormPage> {
  static const int _detailMaxChars = 1000;

  final TextEditingController _chainageFrom = TextEditingController();
  final TextEditingController _chainageTo = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _actionTaken = TextEditingController();
  final TextEditingController _reportedBy = TextEditingController();
  final TextEditingController _otherName = TextEditingController();
  final TextEditingController _otherDesignation = TextEditingController();
  final TextEditingController _verificationRemarks = TextEditingController();

  IssueFormMaster _master = IssueFormMaster.empty;
  IssueDetail _detail = IssueDetail.empty;
  bool _seeded = false;
  bool _reportedLoadError = false;
  bool _saving = false;
  bool _verifying = false;
  int _cascadeBusyCount = 0;
  String? _downloadingFileName;

  int _contractsReqId = 0;
  int _contractDepsReqId = 0;
  int _structuresReqId = 0;
  int _componentsReqId = 0;
  int _titlesReqId = 0;

  String _savedProjectId = '';
  IssueFormOption? _savedProjectOption;
  IssueFormOption? _savedContractOption;

  String _projectId = '';
  String _contractId = '';
  String _contractTypeFk = '';
  List<String> _selectedStructureTypes = <String>[];
  List<IssueStructureItem> _selectedStructures = <IssueStructureItem>[];
  List<IssueComponentItem> _selectedComponents = <IssueComponentItem>[];

  String _categoryId = '';
  String _titleId = '';
  String _priorityId = '';
  String _statusId = '';
  DateTime? _deadline;

  String _otherOrgId = '';
  String _railwayId = '';
  String _responsibleId = '';
  String _escalatedId = '';
  DateTime? _assignedDate;
  DateTime? _resolvedDate;
  DateTime? _escalatedDate;

  List<IssueFormOption> _contracts = <IssueFormOption>[];
  List<String> _structureTypeOptions = <String>[];
  List<IssueStructureItem> _structureOptions = <IssueStructureItem>[];
  List<IssueComponentItem> _componentOptions = <IssueComponentItem>[];
  List<IssueFormOption> _categoryOptions = <IssueFormOption>[];
  List<IssueFormOption> _titleOptions = <IssueFormOption>[];

  final List<_AttachmentDraft> _attachments = <_AttachmentDraft>[];

  String get _issueId => widget.issueId.trim();

  bool get _editing => _issueId.isNotEmpty;

  bool get _isRejected =>
      _editing && _detail.statusFk.trim().toLowerCase() == 'rejected';

  bool get _isToBeVerified =>
      _editing && _detail.statusFk.trim().toLowerCase() == 'to be verified';

  bool get _isFormEditable =>
      !_editing || (!_detail.readonlyForm && !_isRejected);

  bool get _isStatusEditable =>
      _editing && _isFormEditable && !_isToBeVerified && !_isRejected;

  bool get _busy => _saving || _verifying || _cascadeBusyCount > 0;

  @override
  void didUpdateWidget(covariant AddIssueFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.issueId.trim() != _issueId) {
      _resetForNewIssue();
    }
  }

  void _resetForNewIssue() {
    _contractsReqId++;
    _contractDepsReqId++;
    _structuresReqId++;
    _componentsReqId++;
    _titlesReqId++;
    _chainageFrom.clear();
    _chainageTo.clear();
    _location.clear();
    _description.clear();
    _actionTaken.clear();
    _reportedBy.clear();
    _otherName.clear();
    _otherDesignation.clear();
    _verificationRemarks.clear();
    setState(() {
      _seeded = false;
      _reportedLoadError = false;
      _saving = false;
      _verifying = false;
      _cascadeBusyCount = 0;
      _master = IssueFormMaster.empty;
      _detail = IssueDetail.empty;
      _savedProjectId = '';
      _savedProjectOption = null;
      _savedContractOption = null;
      _projectId = '';
      _contractId = '';
      _contractTypeFk = '';
      _selectedStructureTypes = <String>[];
      _selectedStructures = <IssueStructureItem>[];
      _selectedComponents = <IssueComponentItem>[];
      _categoryId = '';
      _titleId = '';
      _priorityId = '';
      _statusId = '';
      _deadline = null;
      _otherOrgId = '';
      _railwayId = '';
      _responsibleId = '';
      _escalatedId = '';
      _assignedDate = null;
      _resolvedDate = null;
      _escalatedDate = null;
      _contracts = <IssueFormOption>[];
      _structureTypeOptions = <String>[];
      _structureOptions = <IssueStructureItem>[];
      _componentOptions = <IssueComponentItem>[];
      _categoryOptions = <IssueFormOption>[];
      _titleOptions = <IssueFormOption>[];
      _attachments.clear();
    });
  }

  @override
  void dispose() {
    _chainageFrom.dispose();
    _chainageTo.dispose();
    _location.dispose();
    _description.dispose();
    _actionTaken.dispose();
    _reportedBy.dispose();
    _otherName.dispose();
    _otherDesignation.dispose();
    _verificationRemarks.dispose();
    super.dispose();
  }

  void _seed(IssueFormMaster master, IssueDetail? detail) {
    if (_seeded) {
      return;
    }
    final AuthSession? session = ref.read(authControllerProvider).valueOrNull;
    final String sessionReportedBy = formatIssueReportedBy(
      userName: session?.userName ?? '',
      designation: session?.designation ?? '',
    );

    final IssueDetail issue = detail ?? IssueDetail.empty;
    final String savedProjectId = issue.projectIdFk.isNotEmpty
        ? issue.projectIdFk
        : _projectForContract(master, issue.contractIdFk);

    _chainageFrom.text = issue.impactedChainageFrom;
    _chainageTo.text = issue.impactedChainageTo;
    _location.text = issue.location;
    _description.text = issue.description;
    _actionTaken.text = issue.correctiveMeasure;
    _otherName.text = issue.otherOrgResponsiblePersonName;
    _otherDesignation.text = issue.otherOrgResponsiblePersonDesignation;
    _reportedBy.text = _editing
        ? (issue.reportedBy.isNotEmpty ? issue.reportedBy : sessionReportedBy)
        : sessionReportedBy;
    _verificationRemarks.clear();

    final String initialProjectId = _editing
        ? _match(master.projects, savedProjectId)
        : '';
    final String initialContractId = _editing ? issue.contractIdFk : '';
    final String initialCategoryId = _editing
        ? _match(master.categories, issue.categoryFk)
        : '';
    final String initialTitleId = _editing ? issue.title : '';
    final String initialStatusId = _editing
        ? (issue.statusFk.isNotEmpty ? issue.statusFk : issue.existingStatusFk)
        : '';

    final String rawResponsible = issue.responsiblePersonUserId.isNotEmpty
        ? issue.responsiblePersonUserId
        : issue.responsiblePerson;
    final String rawEscalated = issue.escalatedToUserId.isNotEmpty
        ? issue.escalatedToUserId
        : issue.escalatedTo;

    setState(() {
      _seeded = true;
      _master = master;
      _detail = issue;
      _savedProjectId = savedProjectId;
      _savedProjectOption = _editing && savedProjectId.isNotEmpty
          ? IssueFormOption(
              id: savedProjectId,
              label: issue.projectName.isNotEmpty
                  ? issue.projectName
                  : savedProjectId,
            )
          : null;
      _savedContractOption = _editing && issue.contractIdFk.isNotEmpty
          ? IssueFormOption(
              id: issue.contractIdFk,
              label: issue.contractShortName.isNotEmpty
                  ? issue.contractShortName
                  : issue.contractIdFk,
              projectId: savedProjectId,
            )
          : null;

      _projectId = initialProjectId;
      _contractId = initialContractId;
      _contractTypeFk = _findContractType(initialContractId, master.contracts);
      _selectedStructureTypes = _editing
          ? List<String>.from(issue.structureTypes)
          : <String>[];
      _selectedStructures = _editing
          ? List<IssueStructureItem>.from(issue.structures)
          : <IssueStructureItem>[];
      _selectedComponents = _editing
          ? List<IssueComponentItem>.from(issue.components)
          : <IssueComponentItem>[];
      _categoryId = initialCategoryId;
      _titleId = initialTitleId;
      _priorityId = _editing ? _match(master.priorities, issue.priorityFk) : '';
      _statusId = initialStatusId;
      _deadline = _editing ? parseIssueApiDate(issue.date) : null;

      _otherOrgId = _editing
          ? _match(master.otherOrganizations, issue.otherOrganization)
          : '';
      _railwayId = _resolveRailwayId(master.railways, issue.zonalRailwayFk);
      _responsibleId = _editing
          ? _match(master.responsiblePersons, rawResponsible)
          : '';
      _escalatedId = _editing ? _match(master.escalatedTo, rawEscalated) : '';
      _assignedDate = _editing ? parseIssueApiDate(issue.assignedDate) : null;
      _resolvedDate = _editing ? parseIssueApiDate(issue.resolvedDate) : null;
      _escalatedDate = _editing
          ? parseIssueApiDate(issue.escalationDate)
          : null;

      _contracts = _editing
          ? issueContractsForProject(master.contracts, initialProjectId)
          : <IssueFormOption>[];
      _structureTypeOptions = <String>[];
      _structureOptions = List<IssueStructureItem>.from(_selectedStructures);
      _componentOptions = List<IssueComponentItem>.from(_selectedComponents);
      _categoryOptions = _editing && initialContractId.isNotEmpty
          ? List<IssueFormOption>.from(master.categories)
          : <IssueFormOption>[];
      _titleOptions = _editing && initialCategoryId.isNotEmpty
          ? List<IssueFormOption>.from(master.titles)
          : <IssueFormOption>[];

      _attachments
        ..clear()
        ..addAll(<_AttachmentDraft>[
          if (_editing)
            for (final IssueFileItem file in issue.files)
              _AttachmentDraft(
                issueFileId: file.issueFileId,
                fileType: file.issueFileTypeFk,
                fileName: file.fileName,
              ),
        ]);
    });

    if (_editing) {
      _hydrateEditCascades();
    }
  }

  Future<void> _hydrateEditCascades() async {
    final IssueRemoteDataSource ds = ref.read(issueRemoteDataSourceProvider);
    final int contractsReq = ++_contractsReqId;
    final int depsReq = ++_contractDepsReqId;
    final int structsReq = ++_structuresReqId;
    final int compsReq = ++_componentsReqId;
    final int titlesReq = ++_titlesReqId;

    setState(() => _cascadeBusyCount++);
    try {
      List<IssueFormOption> loadedContracts = _contracts;
      if (_projectId.isNotEmpty) {
        try {
          loadedContracts = await ds.fetchIssueFormContracts(_projectId);
        } on Object {
          // Keep master fallback if cascade endpoint fails transiently.
        }
      }
      if (!mounted || contractsReq != _contractsReqId) {
        return;
      }
      final String resolvedContractType = _findContractType(
        _contractId,
        <IssueFormOption>[...loadedContracts, ..._master.contracts],
      );
      setState(() {
        _contracts = loadedContracts;
        if (resolvedContractType.isNotEmpty) {
          _contractTypeFk = resolvedContractType;
        }
      });

      final List<Future<void>> tasks = <Future<void>>[];

      if (_contractId.isNotEmpty) {
        tasks.add(() async {
          try {
            final List<String> types = await ds.fetchIssueFormStructureTypes(
              _contractId,
            );
            if (!mounted || depsReq != _contractDepsReqId) {
              return;
            }
            setState(() => _structureTypeOptions = types);
          } on Object {
            // Preserve existing selections on failure.
          }
        }());

        if (_contractTypeFk.isNotEmpty) {
          tasks.add(() async {
            try {
              final List<IssueFormOption> cats = await ds
                  .fetchIssueFormCategories(_contractTypeFk);
              if (!mounted || depsReq != _contractDepsReqId) {
                return;
              }
              if (cats.isNotEmpty) {
                setState(() => _categoryOptions = cats);
              }
            } on Object {
              // Keep master.categories fallback.
            }
          }());
        }
      }

      if (_contractId.isNotEmpty && _selectedStructureTypes.isNotEmpty) {
        tasks.add(() async {
          try {
            final List<IssueStructureItem> structs = await ds
                .fetchIssueFormStructures(
                  contractIdFk: _contractId,
                  structureTypes: _selectedStructureTypes,
                );
            if (!mounted || structsReq != _structuresReqId) {
              return;
            }
            setState(() => _structureOptions = structs);
          } on Object {
            // Keep prefilled structures.
          }
        }());
      }

      if (_contractId.isNotEmpty && _selectedStructures.isNotEmpty) {
        tasks.add(() async {
          try {
            final List<IssueComponentItem> comps = await ds
                .fetchIssueFormComponents(
                  contractIdFk: _contractId,
                  structureIds: _selectedStructures
                      .map((IssueStructureItem item) => item.structureId)
                      .toList(growable: false),
                );
            if (!mounted || compsReq != _componentsReqId) {
              return;
            }
            setState(() => _componentOptions = comps);
          } on Object {
            // Keep prefilled components.
          }
        }());
      }

      if (_categoryId.isNotEmpty) {
        tasks.add(() async {
          try {
            final List<IssueFormOption> titles = await ds.fetchIssueFormTitles(
              _categoryId,
            );
            if (!mounted || titlesReq != _titlesReqId) {
              return;
            }
            if (titles.isNotEmpty) {
              setState(() => _titleOptions = titles);
            }
          } on Object {
            // Keep master.titles fallback.
          }
        }());
      }

      await Future.wait(tasks);
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  String _projectForContract(IssueFormMaster master, String contractId) {
    for (final IssueFormOption contract in master.contracts) {
      if (contract.id == contractId && contract.projectId.isNotEmpty) {
        return contract.projectId;
      }
    }
    return '';
  }

  String _findContractType(
    String contractId,
    List<IssueFormOption> candidates,
  ) {
    if (contractId.isEmpty) {
      return '';
    }
    for (final IssueFormOption option in candidates) {
      if (option.id == contractId && option.contractTypeFk.isNotEmpty) {
        return option.contractTypeFk;
      }
    }
    return '';
  }

  String _match(List<IssueFormOption> options, String raw) {
    final String value = raw.trim();
    if (value.isEmpty) {
      return '';
    }
    for (final IssueFormOption option in options) {
      if (option.id == value || option.label == value) {
        return option.id;
      }
    }
    return value;
  }

  /// Live web posts `zonal_railway_fk` (e.g. `SWR`) on every update.
  String _resolveRailwayId(List<IssueFormOption> railways, String raw) {
    final String matched = _match(railways, raw);
    if (matched.isNotEmpty) {
      return matched;
    }
    if (railways.length == 1) {
      return railways.first.id;
    }
    for (final IssueFormOption option in railways) {
      final String id = option.id.trim().toUpperCase();
      final String label = option.label.trim().toUpperCase();
      if (id == 'SWR' || label == 'SWR') {
        return option.id;
      }
    }
    return raw.trim();
  }

  void _reportLoadError(Object error) {
    if (!mounted || _reportedLoadError) {
      return;
    }
    _reportedLoadError = true;
    final String message = error is DioException
        ? userFriendlyErrorMessage(error)
        : 'Could not load the issue form. Please try again.';
    AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: 'Load Failed',
      message: message,
    );
  }

  void _retry() {
    setState(() {
      _reportedLoadError = false;
      _seeded = false;
    });
    ref.invalidate(issueFormMasterProvider(_issueId));
    if (_editing) {
      ref.invalidate(issueDetailProvider(_issueId));
    }
  }

  Future<void> _selectProject(String id) async {
    if (id == _projectId) {
      return;
    }
    final int reqId = ++_contractsReqId;
    _contractDepsReqId++;
    _structuresReqId++;
    _componentsReqId++;
    _titlesReqId++;
    setState(() {
      _projectId = id;
      _contractId = '';
      _contractTypeFk = '';
      _contracts = <IssueFormOption>[];
      _clearContractChildren();
    });
    if (id.isEmpty) {
      return;
    }
    setState(() => _cascadeBusyCount++);
    try {
      final List<IssueFormOption> next = await ref
          .read(issueRemoteDataSourceProvider)
          .fetchIssueFormContracts(id);
      if (!mounted || reqId != _contractsReqId) {
        return;
      }
      setState(() => _contracts = next);
    } on DioException catch (e) {
      if (!mounted || reqId != _contractsReqId) {
        return;
      }
      _showCascadeNotice(userFriendlyErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  Future<void> _selectContract(String id) async {
    if (id == _contractId) {
      return;
    }
    final int reqId = ++_contractDepsReqId;
    _structuresReqId++;
    _componentsReqId++;
    _titlesReqId++;
    final String contractType = _findContractType(id, <IssueFormOption>[
      ..._contracts,
      ..._master.contracts,
    ]);
    setState(() {
      _contractId = id;
      _contractTypeFk = contractType;
      _clearContractChildren();
    });
    if (id.isEmpty) {
      return;
    }
    final IssueRemoteDataSource ds = ref.read(issueRemoteDataSourceProvider);
    setState(() => _cascadeBusyCount++);
    try {
      final Future<List<String>> typesFuture = ds.fetchIssueFormStructureTypes(
        id,
      );
      final Future<List<IssueFormOption>> categoriesFuture =
          contractType.isNotEmpty
          ? ds.fetchIssueFormCategories(contractType)
          : Future<List<IssueFormOption>>.value(_master.categories);
      final List<dynamic> results = await Future.wait<dynamic>(
        <Future<dynamic>>[typesFuture, categoriesFuture],
      );
      if (!mounted || reqId != _contractDepsReqId) {
        return;
      }
      final List<String> types = results[0] as List<String>;
      final List<IssueFormOption> rawCategories =
          results[1] as List<IssueFormOption>;
      setState(() {
        _structureTypeOptions = types;
        _categoryOptions = rawCategories.isNotEmpty
            ? rawCategories
            : List<IssueFormOption>.from(_master.categories);
      });
    } on DioException catch (e) {
      if (!mounted || reqId != _contractDepsReqId) {
        return;
      }
      setState(() {
        _categoryOptions = List<IssueFormOption>.from(_master.categories);
      });
      _showCascadeNotice(userFriendlyErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  void _clearContractChildren() {
    _selectedStructureTypes = <String>[];
    _selectedStructures = <IssueStructureItem>[];
    _selectedComponents = <IssueComponentItem>[];
    _structureTypeOptions = <String>[];
    _structureOptions = <IssueStructureItem>[];
    _componentOptions = <IssueComponentItem>[];
    _categoryId = '';
    _titleId = '';
    _categoryOptions = <IssueFormOption>[];
    _titleOptions = <IssueFormOption>[];
  }

  Future<void> _selectStructureTypes(List<String> nextTypes) async {
    final int reqId = ++_structuresReqId;
    _componentsReqId++;
    setState(() {
      _selectedStructureTypes = List<String>.from(nextTypes);
      if (nextTypes.isEmpty) {
        _structureOptions = <IssueStructureItem>[];
        _selectedStructures = <IssueStructureItem>[];
        _componentOptions = <IssueComponentItem>[];
        _selectedComponents = <IssueComponentItem>[];
      }
    });
    if (_contractId.isEmpty || nextTypes.isEmpty) {
      return;
    }
    setState(() => _cascadeBusyCount++);
    try {
      final List<IssueStructureItem> nextStructures = await ref
          .read(issueRemoteDataSourceProvider)
          .fetchIssueFormStructures(
            contractIdFk: _contractId,
            structureTypes: nextTypes,
          );
      if (!mounted || reqId != _structuresReqId) {
        return;
      }
      final Set<String> allowedIds = <String>{
        for (final IssueStructureItem item in nextStructures) item.structureId,
      };
      final List<IssueStructureItem> keptStructures = _selectedStructures
          .where(
            (IssueStructureItem item) => allowedIds.contains(item.structureId),
          )
          .toList(growable: false);
      setState(() {
        _structureOptions = nextStructures;
        _selectedStructures = keptStructures;
      });
      if (keptStructures.isEmpty) {
        setState(() {
          _componentOptions = <IssueComponentItem>[];
          _selectedComponents = <IssueComponentItem>[];
        });
      } else {
        await _reloadComponents(keptStructures);
      }
    } on DioException catch (e) {
      if (!mounted || reqId != _structuresReqId) {
        return;
      }
      _showCascadeNotice(userFriendlyErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  Future<void> _selectStructures(List<String> nextStructureIds) async {
    final Map<String, IssueStructureItem> lookup = <String, IssueStructureItem>{
      for (final IssueStructureItem item in _selectedStructures)
        item.structureId: item,
      for (final IssueStructureItem item in _structureOptions)
        item.structureId: item,
    };
    final List<IssueStructureItem> nextStructures = <IssueStructureItem>[
      for (final String id in nextStructureIds)
        lookup[id] ?? IssueStructureItem(structureId: id, structure: id),
    ];
    setState(() {
      _selectedStructures = nextStructures;
    });
    await _reloadComponents(nextStructures);
  }

  Future<void> _reloadComponents(List<IssueStructureItem> structures) async {
    final int reqId = ++_componentsReqId;
    if (_contractId.isEmpty || structures.isEmpty) {
      setState(() {
        _componentOptions = <IssueComponentItem>[];
        _selectedComponents = <IssueComponentItem>[];
      });
      return;
    }
    setState(() => _cascadeBusyCount++);
    try {
      final List<IssueComponentItem> nextComponents = await ref
          .read(issueRemoteDataSourceProvider)
          .fetchIssueFormComponents(
            contractIdFk: _contractId,
            structureIds: structures
                .map((IssueStructureItem item) => item.structureId)
                .toList(growable: false),
          );
      if (!mounted || reqId != _componentsReqId) {
        return;
      }
      final Set<String> allowedKeys = <String>{
        for (final IssueComponentItem item in nextComponents) item.key,
      };
      final Map<String, IssueComponentItem> byKey =
          <String, IssueComponentItem>{
            for (final IssueComponentItem item in nextComponents)
              item.key: item,
          };
      setState(() {
        _componentOptions = nextComponents;
        _selectedComponents = <IssueComponentItem>[
          for (final IssueComponentItem item in _selectedComponents)
            if (allowedKeys.contains(item.key)) byKey[item.key] ?? item,
        ];
      });
    } on DioException catch (e) {
      if (!mounted || reqId != _componentsReqId) {
        return;
      }
      _showCascadeNotice(userFriendlyErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  void _selectComponents(List<String> nextKeys) {
    final Map<String, IssueComponentItem> lookup = <String, IssueComponentItem>{
      for (final IssueComponentItem item in _selectedComponents) item.key: item,
      for (final IssueComponentItem item in _componentOptions) item.key: item,
    };
    setState(() {
      _selectedComponents = <IssueComponentItem>[
        for (final String key in nextKeys)
          if (lookup.containsKey(key)) lookup[key]!,
      ];
    });
  }

  Future<void> _selectCategory(String id) async {
    if (id == _categoryId) {
      return;
    }
    final int reqId = ++_titlesReqId;
    setState(() {
      _categoryId = id;
      _titleId = '';
      _titleOptions = <IssueFormOption>[];
    });
    if (id.isEmpty) {
      return;
    }
    setState(() => _cascadeBusyCount++);
    try {
      final List<IssueFormOption> titles = await ref
          .read(issueRemoteDataSourceProvider)
          .fetchIssueFormTitles(id);
      if (!mounted || reqId != _titlesReqId) {
        return;
      }
      setState(() => _titleOptions = titles);
    } on DioException catch (e) {
      if (!mounted || reqId != _titlesReqId) {
        return;
      }
      _showCascadeNotice(userFriendlyErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _cascadeBusyCount--);
      }
    }
  }

  void _selectOtherOrg(String id) {
    setState(() {
      if (_otherOrgId != id) {
        _otherName.clear();
        _otherDesignation.clear();
      }
      _otherOrgId = id;
    });
  }

  void _showCascadeNotice(String message) {
    if (!mounted || message.trim().isEmpty) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<IssueFormOption> get _projectOptions {
    List<IssueFormOption> list = _master.projects;
    if (_editing &&
        _savedProjectOption != null &&
        !list.any((IssueFormOption o) => o.id == _savedProjectOption!.id)) {
      list = <IssueFormOption>[_savedProjectOption!, ...list];
    }
    return _withId(list, _projectId, _master.projects);
  }

  List<IssueFormOption> get _contractOptions {
    List<IssueFormOption> list = _contracts;
    if (_editing &&
        _savedContractOption != null &&
        _projectId == _savedProjectId &&
        !list.any((IssueFormOption o) => o.id == _savedContractOption!.id)) {
      list = <IssueFormOption>[_savedContractOption!, ...list];
    }
    return _withId(list, _contractId, _master.contracts);
  }

  List<RfiFilterOption> get _structureTypeFilterOptions {
    final List<RfiFilterOption> list = <RfiFilterOption>[
      for (final String type in _structureTypeOptions)
        RfiFilterOption(id: type, label: type),
    ];
    for (final String id in _selectedStructureTypes) {
      if (!list.any((RfiFilterOption o) => o.id == id)) {
        list.add(RfiFilterOption(id: id, label: id));
      }
    }
    return list;
  }

  List<RfiFilterOption> get _structureFilterOptions {
    final List<RfiFilterOption> list = <RfiFilterOption>[
      for (final IssueStructureItem item in _structureOptions)
        RfiFilterOption(id: item.structureId, label: item.displayLabel),
    ];
    for (final IssueStructureItem item in _selectedStructures) {
      if (!list.any((RfiFilterOption o) => o.id == item.structureId)) {
        list.add(
          RfiFilterOption(id: item.structureId, label: item.displayLabel),
        );
      }
    }
    return list;
  }

  List<RfiFilterOption> get _componentFilterOptions {
    final Map<String, String> structureNames = <String, String>{
      for (final IssueStructureItem item in _selectedStructures)
        if (item.structure.isNotEmpty) item.structureId: item.structure,
      for (final IssueStructureItem item in _structureOptions)
        if (item.structure.isNotEmpty) item.structureId: item.structure,
    };
    String labelFor(IssueComponentItem item) {
      if (item.structure.trim().isNotEmpty) {
        return item.label;
      }
      final String resolvedStructure = structureNames[item.structureId] ?? '';
      if (resolvedStructure.isNotEmpty && item.component.trim().isNotEmpty) {
        return '$resolvedStructure - ${item.component.trim()}';
      }
      return item.label;
    }

    final List<RfiFilterOption> list = <RfiFilterOption>[
      for (final IssueComponentItem item in _componentOptions)
        RfiFilterOption(id: item.key, label: labelFor(item)),
    ];
    for (final IssueComponentItem item in _selectedComponents) {
      if (!list.any((RfiFilterOption o) => o.id == item.key)) {
        list.add(RfiFilterOption(id: item.key, label: labelFor(item)));
      }
    }
    return list;
  }

  List<IssueFormOption> get _categoryDropdownOptions {
    final List<IssueFormOption> base = _categoryOptions.isNotEmpty
        ? _categoryOptions
        : (_contractId.isNotEmpty ? _master.categories : <IssueFormOption>[]);
    return _withId(base, _categoryId, _master.categories);
  }

  List<IssueFormOption> get _titleDropdownOptions {
    return _withId(_titleOptions, _titleId, _master.titles);
  }

  List<IssueFormOption> get _editableStatusOptions {
    final List<IssueFormOption> filtered = filterEditableIssueStatuses(
      _master.statuses,
    );
    if (_isToBeVerified || _isRejected) {
      return _withId(filtered, _statusId, _master.statuses);
    }
    return _withId(filtered, _statusId, filtered);
  }

  List<IssueFormOption> _withId(
    List<IssueFormOption> options,
    String id,
    List<IssueFormOption> catalog,
  ) {
    if (id.isEmpty ||
        options.any((IssueFormOption option) => option.id == id)) {
      return options;
    }
    IssueFormOption current = IssueFormOption(id: id, label: id);
    for (final IssueFormOption option in catalog) {
      if (option.id == id) {
        current = option;
        break;
      }
    }
    return <IssueFormOption>[current, ...options];
  }

  String? _validationMessage() {
    if (_projectId.isEmpty) {
      return 'Please select a project.';
    }
    if (_contractId.isEmpty) {
      return 'Please select a contract.';
    }
    if (_categoryId.isEmpty) {
      return 'Please select an issue category.';
    }
    if (_titleId.isEmpty) {
      return 'Please select a short description.';
    }
    if (_priorityId.isEmpty) {
      return 'Please select an issue priority.';
    }
    if (_otherOrgId.isEmpty) {
      return 'Please select a responsible organization.';
    }
    if (_reportedBy.text.trim().isEmpty) {
      return 'Reported by is required.';
    }
    if (_editing) {
      if (_statusId.isEmpty) {
        return 'Please select an issue status.';
      }
      final String statusLower = _statusId.trim().toLowerCase();
      if (statusLower == 'assigned' ||
          statusLower == 'escalated' ||
          statusLower == 'closed') {
        if (_assignedDate == null) {
          return 'Please select an assigned date.';
        }
        if (_responsibleId.isEmpty) {
          return 'Please select a responsible person from SWR.';
        }
      }
      if (statusLower == 'escalated') {
        if (_escalatedDate == null) {
          return 'Please select an escalation date.';
        }
        if (_escalatedId.isEmpty) {
          return 'Please select who the issue is escalated to.';
        }
      }
      if (statusLower == 'closed') {
        if (_resolvedDate == null) {
          return 'Please select a resolved date.';
        }
      }
    }
    if (_master.fileTypes.isNotEmpty) {
      for (final _AttachmentDraft row in _attachments) {
        if (row.issueFileId.isEmpty && row.fileType.isEmpty) {
          return 'Please select a file type for "${row.fileName}".';
        }
      }
    }
    return null;
  }

  Future<void> _pickAttachments() async {
    if (!_isFormEditable || _busy) {
      return;
    }
    final FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: true,
      withData: false,
    );
    if (picked == null || picked.files.isEmpty) {
      return;
    }
    final String defaultFileType = _master.fileTypes.isNotEmpty
        ? _master.fileTypes.first.id
        : '';
    final Set<String> existingPaths = <String>{
      for (final _AttachmentDraft item in _attachments)
        if (item.localPath != null && item.localPath!.isNotEmpty)
          item.localPath!,
    };
    final List<_AttachmentDraft> added = <_AttachmentDraft>[];
    for (final PlatformFile file in picked.files) {
      final String? path = file.path;
      if (path == null || path.isEmpty || existingPaths.contains(path)) {
        continue;
      }
      final String name = file.name.trim().isNotEmpty
          ? file.name.trim()
          : p.basename(path);
      added.add(
        _AttachmentDraft(
          issueFileId: '',
          fileType: defaultFileType,
          fileName: name,
          localPath: path,
        ),
      );
      existingPaths.add(path);
    }
    if (added.isEmpty || !mounted) {
      return;
    }
    setState(() {
      _attachments.addAll(added);
    });
  }

  Future<void> _openAttachment(_AttachmentDraft row) async {
    if (_downloadingFileName != null) {
      return;
    }
    if (row.localPath != null && row.localPath!.isNotEmpty) {
      try {
        final Uint8List bytes = await File(row.localPath!).readAsBytes();
        if (!mounted) {
          return;
        }
        await openIssueAttachmentBytes(
          context,
          bytes: bytes,
          fileName: row.fileName,
        );
      } on Object {
        if (!mounted) {
          return;
        }
        await AppDialog.show(
          context,
          variant: AppDialogVariant.error,
          title: 'Attachment',
          message: 'Could not open "${row.fileName}".',
        );
      }
      return;
    }
    if (row.fileName.trim().isEmpty) {
      return;
    }
    final String effectiveIssueId = _detail.issueId.trim().isNotEmpty
        ? _detail.issueId.trim()
        : _issueId;
    setState(() => _downloadingFileName = row.fileName);
    ({Uint8List bytes, String fileName})? downloaded;
    String? errorMessage;
    try {
      downloaded = await ref
          .read(issueRemoteDataSourceProvider)
          .downloadAttachment(
            issueId: effectiveIssueId,
            fileName: row.fileName,
          );
    } on DioException catch (e) {
      errorMessage = userFriendlyErrorMessage(e);
    } on StateError catch (e) {
      errorMessage = e.message;
    } finally {
      if (mounted) {
        setState(() => _downloadingFileName = null);
      }
    }
    if (!mounted) {
      return;
    }
    if (errorMessage != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Download Failed',
        message: errorMessage,
      );
      return;
    }
    if (downloaded != null) {
      await openIssueAttachmentBytes(
        context,
        bytes: downloaded.bytes,
        fileName: downloaded.fileName,
      );
    }
  }

  Future<void> _submit() async {
    if (!_isFormEditable || _busy) {
      return;
    }
    final String? validationError = _validationMessage();
    if (validationError != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Required',
        message: validationError,
      );
      return;
    }

    final IssueRemoteDataSource ds = ref.read(issueRemoteDataSourceProvider);
    final List<IssueAttachmentUploadItem> uploadItems =
        <IssueAttachmentUploadItem>[
          for (final _AttachmentDraft row in _attachments)
            IssueAttachmentUploadItem(
              issueFileId: row.issueFileId,
              issueFileType: row.fileType,
              fileName: row.fileName,
              localPath: row.localPath ?? '',
            ),
        ];

    setState(() => _saving = true);
    String? serverMessage;
    String? errorMessage;
    try {
      final List<String> structureIds = _selectedStructures
          .map((IssueStructureItem item) => item.structureId)
          .toList(growable: false);
      if (_editing) {
        serverMessage = await ds.updateIssue(
          fields: buildIssueMutationScalarFields(
            issueId: _issueId,
            statusFk: _isToBeVerified ? 'To Be Verified' : _statusId,
            contractIdFk: _contractId,
            projectIdFk: _projectId,
            impactedChainageFrom: _chainageFrom.text.trim(),
            impactedChainageTo: _chainageTo.text.trim(),
            categoryFk: _categoryId,
            title: _titleId,
            priorityFk: _priorityId,
            description: _description.text.trim(),
            correctiveMeasure: _actionTaken.text.trim(),
            date: formatIssueApiDate(_deadline),
            location: _location.text.trim(),
            otherOrganization: _otherOrgId,
            zonalRailwayFk: _railwayId,
            otherOrgResponsiblePersonName: _otherName.text.trim(),
            otherOrgResponsiblePersonDesignation: _otherDesignation.text.trim(),
            reportedBy: _reportedBy.text.trim(),
            assignedDate: formatIssueApiDate(_assignedDate),
            resolvedDate: formatIssueApiDate(_resolvedDate),
            escalationDate: formatIssueApiDate(_escalatedDate),
            responsiblePerson: _responsibleId,
            escalatedTo: _escalatedId,
          ),
          structureTypes: _selectedStructureTypes,
          structureIds: structureIds,
          components: _selectedComponents,
          attachments: uploadItems,
        );
      } else {
        // Live add-issue omits status_fk / responsible_person / escalated_to
        // and posts empty lifecycle dates.
        serverMessage = await ds.addIssue(
          fields: buildIssueMutationScalarFields(
            contractIdFk: _contractId,
            projectIdFk: _projectId,
            impactedChainageFrom: _chainageFrom.text.trim(),
            impactedChainageTo: _chainageTo.text.trim(),
            categoryFk: _categoryId,
            title: _titleId,
            priorityFk: _priorityId,
            description: _description.text.trim(),
            correctiveMeasure: _actionTaken.text.trim(),
            date: formatIssueApiDate(_deadline),
            location: _location.text.trim(),
            otherOrganization: _otherOrgId,
            zonalRailwayFk: _railwayId,
            otherOrgResponsiblePersonName: _otherName.text.trim(),
            otherOrgResponsiblePersonDesignation: _otherDesignation.text.trim(),
            reportedBy: _reportedBy.text.trim(),
            assignedDate: '',
            resolvedDate: '',
            escalationDate: '',
          ),
          structureTypes: _selectedStructureTypes,
          structureIds: structureIds,
          components: _selectedComponents,
          attachments: uploadItems,
        );
      }
    } on DioException catch (e) {
      errorMessage = userFriendlyErrorMessage(e);
    } on StateError catch (e) {
      errorMessage = e.message;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
    if (!mounted) {
      return;
    }
    if (errorMessage != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: _editing ? 'Update Failed' : 'Submit Failed',
        message: errorMessage,
      );
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.success,
      title: _editing ? 'Issue Updated' : 'Issue Added',
      message: serverMessage ?? '',
    );
    if (!mounted) {
      return;
    }
    _close(true);
  }

  Future<void> _verify({required bool approve}) async {
    if (!_editing || !_detail.canVerify || _busy) {
      return;
    }
    final String remarks = _verificationRemarks.text.trim();
    if (!approve && remarks.isEmpty) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.info,
        title: 'Remarks Required',
        message: 'Please enter verification remarks before rejecting.',
      );
      return;
    }
    final bool confirmed = await AppDialog.confirm(
      context,
      title: approve ? 'Approve Issue' : 'Reject Issue',
      message: approve
          ? 'Approve and close issue $_issueId?'
          : 'Reject issue $_issueId?',
      primaryLabel: approve ? 'Approve' : 'Reject',
      destructive: !approve,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _verifying = true);
    String? message;
    String? errorMessage;
    try {
      message = await ref
          .read(issueRemoteDataSourceProvider)
          .verifyIssue(
            issueId: _issueId,
            verifyAction: approve ? 'approve' : 'reject',
            verificationRemarks: remarks,
          );
    } on DioException catch (e) {
      errorMessage = userFriendlyErrorMessage(e);
    } on StateError catch (e) {
      errorMessage = e.message;
    } finally {
      if (mounted) {
        setState(() => _verifying = false);
      }
    }
    if (!mounted) {
      return;
    }
    if (errorMessage != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Verification Failed',
        message: errorMessage,
      );
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.success,
      title: approve ? 'Issue Approved' : 'Issue Rejected',
      message: message ?? '',
    );
    if (!mounted) {
      return;
    }
    _close(true);
  }

  void _close([bool saved = false]) {
    if (!mounted) {
      return;
    }
    if (context.canPop()) {
      if (saved && widget.fromNotification) {
        ref.invalidate(issuesControllerProvider);
      }
      context.pop(saved);
    } else {
      if (saved) {
        ref.invalidate(issuesControllerProvider);
      }
      context.go(IssuesPage.routePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<IssueFormMaster> masterAsync = ref.watch(
      issueFormMasterProvider(_issueId),
    );
    final AsyncValue<IssueDetail>? detailAsync = _editing
        ? ref.watch(issueDetailProvider(_issueId))
        : null;
    final Object? loadError = masterAsync.hasError
        ? masterAsync.error
        : (detailAsync != null && detailAsync.hasError)
        ? detailAsync.error
        : null;
    final bool ready =
        loadError == null &&
        masterAsync.hasValue &&
        (!_editing || (detailAsync?.hasValue ?? false));
    if (loadError != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reportLoadError(loadError);
        }
      });
    } else if (ready && !_seeded) {
      final IssueFormMaster master = masterAsync.requireValue;
      final IssueDetail? detail = detailAsync?.asData?.value;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _seeded) {
          return;
        }
        _seed(master, detail);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit Issue ($_issueId)' : 'Add Issue'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _busy ? null : () => _close(false),
        ),
      ),
      body: loadError != null
          ? _ErrorBody(onRetry: _retry)
          : !ready || !_seeded
          ? const AppFullscreenLoader()
          : _form(),
    );
  }

  Widget _form() {
    final String statusLower = _statusId.trim().toLowerCase();
    final bool showAssigned =
        _editing &&
        (statusLower == 'assigned' ||
            statusLower == 'escalated' ||
            statusLower == 'closed');
    final bool showResolved =
        _editing && (statusLower == 'escalated' || statusLower == 'closed');
    final bool showEscalated = _editing && statusLower == 'escalated';
    final bool showOtherOrgPerson =
        _otherOrgId.isNotEmpty ||
        _otherName.text.trim().isNotEmpty ||
        _otherDesignation.text.trim().isNotEmpty;

    return Column(
      children: <Widget>[
        RfiContentLoader(loading: _busy || _downloadingFileName != null),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            children: <Widget>[
              if (_editing && !_isFormEditable)
                _StatusBanner(
                  icon: _detail.canVerify
                      ? Icons.verified_user_outlined
                      : Icons.lock_outline_rounded,
                  color: _detail.canVerify ? Colors.amber : Colors.blueGrey,
                  text: _detail.canVerify
                      ? 'Verification pending - review details and Approve or Reject below.'
                      : 'View only - you do not have permission to update this issue.',
                ),
              ..._buildVerificationBanner(),
              _Section(
                title: 'Project & Location',
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _dropdown(
                          label: 'Project *',
                          options: _projectOptions,
                          selectedId: _projectId,
                          enabled: _isFormEditable && !_busy,
                          onPick: _selectProject,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _dropdown(
                          label: 'Contract *',
                          options: _contractOptions,
                          selectedId: _contractId,
                          enabled:
                              _isFormEditable &&
                              !_busy &&
                              _projectId.isNotEmpty,
                          onPick: _selectContract,
                        ),
                      ),
                    ],
                  ),
                  IssueMultiSelectField(
                    label: 'Structure Type',
                    options: _structureTypeFilterOptions,
                    selectedIds: _selectedStructureTypes,
                    enabled:
                        _isFormEditable && !_busy && _contractId.isNotEmpty,
                    onChanged: _selectStructureTypes,
                  ),
                  IssueMultiSelectField(
                    label: 'Structure',
                    options: _structureFilterOptions,
                    selectedIds: _selectedStructures
                        .map((IssueStructureItem item) => item.structureId)
                        .toList(growable: false),
                    enabled:
                        _isFormEditable &&
                        !_busy &&
                        _contractId.isNotEmpty &&
                        _selectedStructureTypes.isNotEmpty,
                    onChanged: _selectStructures,
                  ),
                  IssueMultiSelectField(
                    label: 'Component',
                    options: _componentFilterOptions,
                    selectedIds: _selectedComponents
                        .map((IssueComponentItem item) => item.key)
                        .toList(growable: false),
                    enabled:
                        _isFormEditable &&
                        !_busy &&
                        _contractId.isNotEmpty &&
                        _selectedStructures.isNotEmpty,
                    onChanged: _selectComponents,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _text(
                          _chainageFrom,
                          label: 'Chainage From',
                          hint: 'e.g. 12.500',
                          enabled: _isFormEditable && !_busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _text(
                          _chainageTo,
                          label: 'Chainage To',
                          hint: 'e.g. 13.200',
                          enabled: _isFormEditable && !_busy,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  _text(
                    _location,
                    label: 'Location / Station / Yard',
                    enabled: _isFormEditable && !_busy,
                    bottomPadding: 2,
                  ),
                ],
              ),
              _Section(
                title: 'Issue Details',
                children: <Widget>[
                  _dropdown(
                    label: 'Issue Category *',
                    options: _categoryDropdownOptions,
                    selectedId: _categoryId,
                    enabled:
                        _isFormEditable && !_busy && _contractId.isNotEmpty,
                    onPick: _selectCategory,
                  ),
                  _dropdown(
                    label: 'Short Description *',
                    options: _titleDropdownOptions,
                    selectedId: _titleId,
                    enabled:
                        _isFormEditable && !_busy && _categoryId.isNotEmpty,
                    onPick: (String id) => setState(() => _titleId = id),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _dropdown(
                          label: 'Issue Priority *',
                          options: _withId(
                            _master.priorities,
                            _priorityId,
                            _master.priorities,
                          ),
                          selectedId: _priorityId,
                          enabled: _isFormEditable && !_busy,
                          onPick: (String id) =>
                              setState(() => _priorityId = id),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _dateField(
                          label: 'Deadline',
                          value: _deadline,
                          enabled: _isFormEditable && !_busy,
                          onPick: (DateTime? date) =>
                              setState(() => _deadline = date),
                        ),
                      ),
                    ],
                  ),
                  _text(
                    _description,
                    label: 'Detailed Description',
                    maxLines: 3,
                    maxLength: _detailMaxChars,
                    enabled: _isFormEditable && !_busy,
                  ),
                  if (_editing && _master.actionTakens.isNotEmpty) ...<Widget>[
                    _HistoryTable(entries: _master.actionTakens),
                    const SizedBox(height: 10),
                  ],
                  _text(
                    _actionTaken,
                    label: 'Action Taken',
                    maxLines: 2,
                    maxLength: _detailMaxChars,
                    enabled: _isFormEditable && !_busy,
                    bottomPadding: 2,
                  ),
                ],
              ),
              _Section(
                title: 'Responsibility & Status',
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _dropdown(
                          label: 'Responsible Org *',
                          options: _withId(
                            _master.otherOrganizations,
                            _otherOrgId,
                            _master.otherOrganizations,
                          ),
                          selectedId: _otherOrgId,
                          enabled: _isFormEditable && !_busy,
                          onPick: _selectOtherOrg,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _text(
                          _reportedBy,
                          label: 'Reported by *',
                          enabled: false,
                        ),
                      ),
                    ],
                  ),
                  if (showOtherOrgPerson)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: _text(
                            _otherName,
                            label: 'Responsible Person',
                            enabled: _isFormEditable && !_busy,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _text(
                            _otherDesignation,
                            label: 'Designation',
                            enabled: _isFormEditable && !_busy,
                          ),
                        ),
                      ],
                    ),
                  if (_editing) ...<Widget>[
                    if (_isToBeVerified || _isRejected)
                      _lockedStatusField()
                    else
                      _dropdown(
                        label: 'Issue Status *',
                        options: _editableStatusOptions,
                        selectedId: _statusId,
                        enabled: _isStatusEditable && !_busy,
                        onPick: (String id) => setState(() => _statusId = id),
                      ),
                    if (showAssigned)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: _dateField(
                              label: 'Assigned Date *',
                              value: _assignedDate,
                              enabled: _isFormEditable && !_busy,
                              onPick: (DateTime? date) =>
                                  setState(() => _assignedDate = date),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _dropdown(
                              label: 'Responsible Person (SWR) *',
                              options: _withId(
                                _master.responsiblePersons,
                                _responsibleId,
                                _master.responsiblePersons,
                              ),
                              selectedId: _responsibleId,
                              enabled: _isFormEditable && !_busy,
                              onPick: (String id) =>
                                  setState(() => _responsibleId = id),
                            ),
                          ),
                        ],
                      ),
                    if (showEscalated)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: _dateField(
                              label: 'Escalated Date *',
                              value: _escalatedDate,
                              enabled: _isFormEditable && !_busy,
                              onPick: (DateTime? date) =>
                                  setState(() => _escalatedDate = date),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _dropdown(
                              label: 'Escalated To *',
                              options: _withId(
                                _master.escalatedTo,
                                _escalatedId,
                                _master.escalatedTo,
                              ),
                              selectedId: _escalatedId,
                              enabled: _isFormEditable && !_busy,
                              onPick: (String id) =>
                                  setState(() => _escalatedId = id),
                            ),
                          ),
                        ],
                      ),
                    if (showResolved)
                      _dateField(
                        label: statusLower == 'closed'
                            ? 'Resolved Date *'
                            : 'Resolved Date',
                        value: _resolvedDate,
                        enabled: _isFormEditable && !_busy,
                        bottomPadding: 2,
                        onPick: (DateTime? date) =>
                            setState(() => _resolvedDate = date),
                      ),
                  ],
                ],
              ),
              _Section(
                title: 'Attachments',
                trailing: _isFormEditable
                    ? TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _busy ? null : _pickAttachments,
                        icon: const Icon(Icons.attach_file_rounded, size: 17),
                        label: const Text('Attach File'),
                      )
                    : null,
                children: <Widget>[
                  if (_attachments.isEmpty)
                    Text(
                      'No attachments',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppPalette.of(context).mutedText,
                      ),
                    )
                  else
                    for (int i = 0; i < _attachments.length; i++)
                      _attachmentRow(i),
                ],
              ),
              if (_editing && _detail.canVerify) _verifierSection(),
            ],
          ),
        ),
        if (_isFormEditable) _actions(),
      ],
    );
  }

  List<Widget> _buildVerificationBanner() {
    if (!_editing) {
      return const <Widget>[];
    }
    final String who = _detail.verifiedByName.isNotEmpty
        ? _detail.verifiedByName
        : _detail.verifiedBy;
    final String dateText = _detail.verifiedDate.isNotEmpty
        ? ' on ${_detail.verifiedDate}'
        : '';
    if (_isRejected) {
      final String reasonText = _detail.verificationRemarks.isNotEmpty
          ? ', Reason: ${_detail.verificationRemarks}'
          : '';
      final String message = who.isNotEmpty
          ? 'Rejected by $who$dateText$reasonText'
          : (_detail.verificationRemarks.isNotEmpty
                ? 'Rejected$dateText, Reason: ${_detail.verificationRemarks}'
                : 'Rejected');
      return <Widget>[
        _StatusBanner(
          icon: Icons.cancel_outlined,
          color: Colors.red,
          text: message,
        ),
      ];
    }
    if (who.isNotEmpty ||
        _detail.verifiedDate.isNotEmpty ||
        _detail.verificationRemarks.isNotEmpty) {
      final String remarksText = _detail.verificationRemarks.isNotEmpty
          ? ' — ${_detail.verificationRemarks}'
          : '';
      final String message = who.isNotEmpty
          ? 'Verified by $who$dateText$remarksText'
          : 'Verified$dateText$remarksText';
      return <Widget>[
        _StatusBanner(
          icon: Icons.check_circle_outline_rounded,
          color: Colors.green,
          text: message,
        ),
      ];
    }
    return const <Widget>[];
  }

  Widget _lockedStatusField() {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Issue Status *',
          suffixIcon: Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: palette.mutedText,
          ),
          filled: true,
          fillColor: palette.fieldFill.withValues(alpha: 0.6),
          isDense: true,
        ),
        child: Text(
          _statusId,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _attachmentRow(int index) {
    final _AttachmentDraft row = _attachments[index];
    final AppPalette palette = AppPalette.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isDownloading = _downloadingFileName == row.fileName;
    final List<IssueFormOption> typeOptions = _withId(
      _master.fileTypes,
      row.fileType,
      _master.fileTypes,
    );

    return Container(
      margin: EdgeInsets.only(bottom: index == _attachments.length - 1 ? 0 : 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: palette.fieldFill,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (typeOptions.isNotEmpty) ...<Widget>[
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 48,
                child: IgnorePointer(
                  ignoring: !_isFormEditable || _busy,
                  child: Opacity(
                    opacity: _isFormEditable ? 1 : 0.75,
                    child: RfiFilterField(
                      label: 'File Type',
                      emptyLabel: 'Select',
                      value: _labelOf(typeOptions, row.fileType),
                      options: <RfiFilterOption>[
                        for (final IssueFormOption option in typeOptions)
                          RfiFilterOption(id: option.id, label: option.label),
                      ],
                      selectedId: row.fileType.isEmpty ? null : row.fileType,
                      onClear: null,
                      onPick: (RfiFilterOption option) {
                        setState(() {
                          _attachments[index] = row.copyWith(
                            fileType: option.id,
                          );
                        });
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 3,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _openAttachment(row),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: <Widget>[
                    isDownloading
                        ? const AppButtonLoader.navy(height: 14)
                        : Icon(
                            row.issueFileId.isEmpty
                                ? Icons.upload_file_rounded
                                : Icons.description_outlined,
                            size: 17,
                            color: colors.primary,
                          ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        row.fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isFormEditable)
            IconButton(
              tooltip: 'Remove attachment',
              visualDensity: VisualDensity.compact,
              onPressed: _busy
                  ? null
                  : () => setState(() => _attachments.removeAt(index)),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
            ),
        ],
      ),
    );
  }

  Widget _verifierSection() {
    return _Section(
      title: 'Verification',
      children: <Widget>[
        _text(
          _verificationRemarks,
          label: 'Verification Remarks',
          hint: 'Required when rejecting; optional when approving',
          maxLines: 3,
          maxLength: _detailMaxChars,
          enabled: !_busy,
          bottomPadding: 10,
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                ),
                onPressed: _busy ? null : () => _verify(approve: false),
                icon: _verifying
                    ? const AppButtonLoader.navy(height: 16)
                    : const Icon(Icons.close_rounded, size: 18),
                label: const Text('Reject'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                ),
                onPressed: _busy ? null : () => _verify(approve: true),
                icon: _verifying
                    ? const AppButtonLoader.navy(height: 16)
                    : const Icon(Icons.check_rounded, size: 18),
                label: const Text('Approve'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actions() {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _busy ? null : () => _close(false),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: _saving
                    ? const AppButtonLoader.navy(height: 16)
                    : Text(_editing ? 'Update' : 'Add'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required List<IssueFormOption> options,
    required String selectedId,
    required ValueChanged<String> onPick,
    bool enabled = true,
  }) {
    final String? value = _labelOf(options, selectedId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 52,
        child: IgnorePointer(
          ignoring: !enabled,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: RfiFilterField(
              label: label,
              emptyLabel: 'Select',
              value: value,
              options: <RfiFilterOption>[
                for (final IssueFormOption option in options)
                  RfiFilterOption(id: option.id, label: option.label),
              ],
              selectedId: selectedId.isEmpty ? null : selectedId,
              onClear: !enabled || selectedId.isEmpty ? null : () => onPick(''),
              onPick: (RfiFilterOption option) => onPick(option.id),
            ),
          ),
        ),
      ),
    );
  }

  String? _labelOf(List<IssueFormOption> options, String id) {
    if (id.isEmpty) {
      return null;
    }
    for (final IssueFormOption option in options) {
      if (option.id == id) {
        return option.label;
      }
    }
    return id;
  }

  Widget _text(
    TextEditingController controller, {
    required String label,
    String? hint,
    int maxLines = 1,
    int? maxLength,
    bool enabled = true,
    TextInputType? keyboardType,
    double bottomPadding = 10,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: TextField(
        controller: controller,
        enabled: enabled,
        readOnly: !enabled,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: maxLines == 1
            ? TextInputAction.next
            : TextInputAction.newline,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime?> onPick,
    bool enabled = true,
    double bottomPadding = 10,
  }) {
    final String text = value == null
        ? 'Select'
        : formatIssueDisplayDate(value);
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: IgnorePointer(
        ignoring: !enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            onTap: () async {
              final DateTime now = DateTime.now();
              final DateTime? picked = await showDatePicker(
                context: context,
                useRootNavigator: true,
                initialDate: value ?? now,
                firstDate: DateTime(now.year - 10),
                lastDate: DateTime(now.year + 10),
              );
              if (picked != null) {
                onPick(DateTime(picked.year, picked.month, picked.day));
              }
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                isDense: true,
                suffixIcon: value != null && enabled
                    ? IconButton(
                        tooltip: 'Clear $label',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 28,
                        ),
                        onPressed: () => onPick(null),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: palette.mutedText,
                        ),
                      )
                    : Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: palette.mutedText,
                      ),
              ),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: value == null
                    ? TextStyle(color: palette.mutedText)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTable extends StatelessWidget {
  const _HistoryTable({required this.entries});

  final List<IssueActionTaken> entries;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle headerStyle = Theme.of(context).textTheme.labelSmall!
        .copyWith(fontWeight: FontWeight.w700, color: palette.mutedText);
    final TextStyle cellStyle = Theme.of(context).textTheme.bodySmall!;

    return Container(
      decoration: BoxDecoration(
        color: palette.fieldFill,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.outlineVariant)),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: Text('Modified By', style: headerStyle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Text('Modified Date', style: headerStyle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text('Action / Comments', style: headerStyle),
                ),
              ],
            ),
          ),
          for (int i = 0; i < entries.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: i == entries.length - 1
                  ? null
                  : BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: Text(entries[i].userName, style: cellStyle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(entries[i].createdDate, style: cellStyle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(entries[i].comment, style: cellStyle),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final MaterialColor color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: dark ? color.withValues(alpha: 0.16) : color.shade50,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(
          color: dark ? color.shade400.withValues(alpha: 0.5) : color.shade300,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: dark ? color.shade200 : color.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: dark ? color.shade100 : color.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.trailing});

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: palette.mutedText,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _AttachmentDraft {
  const _AttachmentDraft({
    required this.issueFileId,
    required this.fileType,
    required this.fileName,
    this.localPath,
  });

  final String issueFileId;
  final String fileType;
  final String fileName;
  final String? localPath;

  _AttachmentDraft copyWith({String? fileType}) {
    return _AttachmentDraft(
      issueFileId: issueFileId,
      fileType: fileType ?? this.fileType,
      fileName: fileName,
      localPath: localPath,
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              'Could not load the issue form.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

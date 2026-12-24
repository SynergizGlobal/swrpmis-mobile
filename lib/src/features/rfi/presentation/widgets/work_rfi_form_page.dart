import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_as_of.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/work_rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/offline_rfi_create.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/work_rfi_form.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class WorkRfiFormPage extends ConsumerStatefulWidget {
  const WorkRfiFormPage({
    super.key,
    this.rfiId,
    this.rfiCode = '',
    this.readOnly = false,
  });

  final int? rfiId;

  /// The RFI number shown in the title, e.g. RFI_W_EW_S1_EFIL_SS1_0001.
  final String rfiCode;

  /// Opens a saved RFI for viewing only: every input is disabled and there is
  /// no Create/Update button. Used by the list's View action.
  final bool readOnly;

  /// Test / semantics keys for labeled select fields (empty hint is generic).
  static const Key structureFieldKey = ValueKey<String>('work_rfi_structure');
  static const Key componentFieldKey = ValueKey<String>('work_rfi_component');
  static const Key elementFieldKey = ValueKey<String>('work_rfi_element');
  static const Key layerFieldKey = ValueKey<String>('work_rfi_layer');
  static const Key activityFieldKey = ValueKey<String>('work_rfi_activity');
  static const Key descriptionFieldKey = ValueKey<String>(
    'work_rfi_description',
  );

  @override
  ConsumerState<WorkRfiFormPage> createState() => _WorkRfiFormPageState();
}

class _WorkRfiFormPageState extends ConsumerState<WorkRfiFormPage> {
  final TextEditingController _description = TextEditingController();
  final TextEditingController _chainageFrom = TextEditingController();
  final TextEditingController _chainageTo = TextEditingController();
  WorkRfiProjectCatalog _catalog = WorkRfiProjectCatalog.empty;
  List<WorkRfiOption> _projects = <WorkRfiOption>[];
  List<WorkRfiContractOption> _contracts = <WorkRfiContractOption>[];
  List<WorkRfiOption> _structureTypes = <WorkRfiOption>[];
  List<WorkRfiOption> _structures = <WorkRfiOption>[];
  List<WorkRfiOption> _componentOptions = <WorkRfiOption>[];
  List<WorkRfiOption> _selectedComponents = <WorkRfiOption>[];
  List<WorkRfiElementOption> _elementOptions = <WorkRfiElementOption>[];
  List<WorkRfiElementOption> _selectedElements = <WorkRfiElementOption>[];
  List<WorkRfiActivityOption> _activityCatalog = <WorkRfiActivityOption>[];
  List<WorkRfiOption> _selectedActivities = <WorkRfiOption>[];
  List<_MeasureRow> _rows = <_MeasureRow>[];
  List<WorkRfiOption> _descriptionOptions = <WorkRfiOption>[];
  List<String> _descriptionIds = <String>[];
  List<WorkRfiOption> _enclosureOptions = <WorkRfiOption>[];
  List<String> _enclosureIds = <String>[];
  List<WorkRfiOption> _representatives = <WorkRfiOption>[];
  String _projectId = '';
  String _contractId = '';
  String _structureType = '';
  String _structureId = '';
  String? _chainageFromError;
  String? _chainageToError;
  List<WorkRfiOption> _layers = <WorkRfiOption>[];
  String _layerId = '';
  String _rfiRequired = '';
  String _typeOfRfi = '';
  // Saved values of the RFI being edited; an unchanged pair is exempt from the
  // Date of Inspection rule (see workRfiValidationMessage).
  String _originalTypeOfRfi = '';
  String _originalDateOfInspection = '';
  String _representativeId = '';
  String _action = workRfiDefaultEditAction;
  WorkRfiDetail? _savedDetail;
  String _representativeName = '';
  DateTime? _submissionDate;
  TimeOfDay? _inspectionTime;
  DateTime? _inspectionDate;
  DateTime? _progressDate;
  bool _ready = false;
  bool _submitting = false;
  bool _loadingContracts = false;
  bool _loadingStructureTypes = false;
  bool _loadingStructures = false;
  bool _loadingComponents = false;
  bool _loadingElements = false;
  bool _loadingActivities = false;
  bool _loadingDescriptions = false;
  bool _loadingEnclosures = false;
  bool _loadingLayers = false;
  int _cascade = 0;
  int _layerTicket = 0;
  int _descriptionTicket = 0;
  int _enclosureTicket = 0;

  bool get _editing => widget.rfiId != null;

  bool get _locked => _submitting || widget.readOnly;

  /// Fields the web edit form greys out: the location head (project to
  /// structure), RFI Required, Type of RFI, the representative and the
  /// inspection date/time. They stay fixed once the RFI is raised.
  bool get _fixedOnEdit => _locked || _editing;

  /// Representative is fixed on edit unless the Action is Reassign.
  bool get _representativeLocked =>
      _locked || (_editing && !workRfiActionUnlocksRepresentative(_action));

  /// Inspection date/time are fixed on edit unless the Action is Rescheduled.
  bool get _scheduleLocked =>
      _locked || (_editing && !workRfiActionUnlocksSchedule(_action));

  String _titleWithCode(String title) {
    final String code = widget.rfiCode.trim();
    return code.isEmpty ? title : '$title ($code)';
  }

  bool get _keepsLocalActivity =>
      !_editing && workRfiIsEarthworkOrBlanketing(_structureType);

  List<WorkRfiOption> get _activityNameOptions {
    if (_keepsLocalActivity && _selectedActivities.isNotEmpty) {
      return _selectedActivities;
    }
    return workRfiUniqueActivityNames(_activityCatalog);
  }

  bool get _busy =>
      !_ready ||
      _submitting ||
      _loadingContracts ||
      _loadingStructureTypes ||
      _loadingStructures ||
      _loadingComponents ||
      _loadingElements ||
      _loadingActivities ||
      _loadingDescriptions ||
      _loadingEnclosures ||
      _loadingLayers;

  WorkRfiRemoteDataSource get _source =>
      ref.read(workRfiRemoteDataSourceProvider);

  bool get _offlineCreate => !_editing && ref.read(offlineModeProvider);

  @override
  void initState() {
    super.initState();
    if (!_editing) {
      _submissionDate = _today();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_bootstrap());
      }
    });
  }

  @override
  void dispose() {
    _description.dispose();
    _chainageFrom.dispose();
    _chainageTo.dispose();
    for (final _MeasureRow row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _bootstrap() async {
    if (!_editing) {
      try {
        final List<WorkRfiOption> projects = _offlineCreate
            ? await OfflineRfiCreate.workProjects(ref.read)
            : await _source.fetchProjectNames();
        if (!mounted) {
          return;
        }
        setState(() {
          _projects = projects;
          _ready = true;
        });
      } on Object catch (error) {
        if (!mounted) {
          return;
        }
        setState(() => _ready = true);
        await _showError('Projects unavailable', error);
      }
      return;
    }
    final WorkRfiDetail? detail = await _guard(
      _source.fetchDetail(widget.rfiId!),
      'Work RFI unavailable',
    );
    if (!mounted) {
      return;
    }
    if (detail == null) {
      Navigator.of(context).pop();
      return;
    }
    final WorkRfiProjectCatalog? catalog = await _guard(
      _source.fetchProjectCatalog(),
      'Projects unavailable',
    );
    if (!mounted) {
      return;
    }
    if (catalog != null) {
      _catalog = catalog;
    }
    _projects = _ensureOption(
      _catalog.projects,
      detail.project,
      detail.project,
    );
    _applyDetail(detail);
    _representatives = _withRepresentative(_representatives);
    unawaited(_loadRepresentatives());
    await _restore(detail);
    if (!mounted) {
      return;
    }
    setState(() => _ready = true);
  }

  /// A new project or contract has its own representatives, so the old
  /// choice and list are dropped.
  void _clearRepresentative() {
    _representativeId = '';
    _representativeName = '';
    _representatives = const <WorkRfiOption>[];
  }

  /// Representatives belong to a contract, so the list is fetched for the
  /// selected contract and refetched whenever the contract changes.
  Future<void> _loadRepresentatives() async {
    final String contractId = _contractId.trim();
    if (contractId.isEmpty) {
      setState(
        () => _representatives = _withRepresentative(const <WorkRfiOption>[]),
      );
      return;
    }
    List<WorkRfiOption> options = const <WorkRfiOption>[];
    try {
      options = _offlineCreate
          ? await OfflineRfiCreate.workRepresentatives(ref.read, contractId)
          : await _source.fetchRepresentatives(contractId);
    } on OfflineCreateLookupMissing catch (error) {
      if (mounted) {
        await _showError('Download required data first', error);
      }
      options = const <WorkRfiOption>[];
    } on Object {
      options = const <WorkRfiOption>[];
    }
    if (!mounted || contractId != _contractId.trim()) {
      return;
    }
    setState(() => _representatives = _withRepresentative(options));
  }

  void _applyDetail(WorkRfiDetail detail) {
    _savedDetail = detail;
    _action = workRfiDefaultEditAction;
    _projectId = detail.project;
    _contractId = detail.contract;
    _structureType = detail.structureType;
    _structureId = detail.structure;
    _rfiRequired = detail.rfiRequired == 'Yes' || detail.rfiRequired == 'No'
        ? detail.rfiRequired
        : '';
    _typeOfRfi = detail.typeOfRfi;
    _originalTypeOfRfi = detail.typeOfRfi;
    _originalDateOfInspection = detail.dateOfInspection;
    _representativeId = detail.userIdOfRepresentative;
    _representativeName = detail.nameOfRepresentative;
    _submissionDate = parseWorkRfiDate(detail.dateOfSubmission) ?? _today();
    _inspectionDate = parseWorkRfiDate(detail.dateOfInspection);
    _progressDate = parseWorkRfiDate(detail.progressDate);
    _inspectionTime = _timeOf(detail.timeOfInspection);
    _description.text = detail.description;
    _descriptionIds = List<String>.from(detail.rfiDescriptionList);
    _enclosureIds = List<String>.from(detail.enclosuresList);
    _chainageFrom.text = detail.chainageFrom;
    _chainageTo.text = detail.chainageTo;
    _layerId = detail.layer;
  }

  Future<void> _restore(WorkRfiDetail detail) async {
    if (detail.project.isEmpty) {
      return;
    }
    final List<WorkRfiContractOption>? contracts = await _guard(
      _contractsFor(detail.project),
      'Contracts unavailable',
    );
    if (!mounted || contracts == null) {
      return;
    }
    _contracts = _ensureContract(contracts, detail.contract, detail.project);
    if (detail.contract.isEmpty) {
      return;
    }
    final List<WorkRfiOption>? types = await _guard(
      _source.fetchStructureTypes(detail.contract),
      'Structure types unavailable',
    );
    if (!mounted || types == null) {
      return;
    }
    _structureTypes = _ensureOption(
      types,
      detail.structureType,
      detail.structureType,
    );
    if (detail.structureType.isEmpty) {
      return;
    }
    if (workRfiShowsLayer(detail.structureType)) {
      final WorkRfiLayerRange range =
          await _readLayerRange(detail.structureType) ??
          const WorkRfiLayerRange(
            minLayer: workRfiDefaultMinLayer,
            maxLayer: workRfiDefaultMaxLayer,
          );
      if (!mounted) {
        return;
      }
      _layers = workRfiLayerOptions(
        minLayer: range.minLayer,
        maxLayer: range.maxLayer,
      );
      if (!_layers.any((WorkRfiOption option) => option.id == _layerId) &&
          _layerId.isNotEmpty) {
        _layers = <WorkRfiOption>[
          ..._layers,
          WorkRfiOption(id: _layerId, label: _layerId),
        ];
      }
    }
    final List<WorkRfiOption>? structures = await _guard(
      _source.fetchStructures(
        contractId: detail.contract,
        structureType: detail.structureType,
      ),
      'Structures unavailable',
    );
    if (!mounted || structures == null) {
      return;
    }
    _structures = _ensureOption(structures, detail.structure, detail.structure);
    if (detail.structure.isEmpty) {
      return;
    }
    final List<WorkRfiOption>? components = await _guard(
      _source.fetchComponents(
        contractId: detail.contract,
        structureId: detail.structure,
        structureType: detail.structureType,
      ),
      'Components unavailable',
    );
    if (!mounted || components == null) {
      return;
    }
    _componentOptions = _ensureManyOptions(
      components,
      _splitCsvIds(detail.component),
    );
    _selectedComponents = _optionsForIds(
      _componentOptions,
      _splitCsvIds(detail.component),
    );
    if (_selectedComponents.isEmpty && detail.component.trim().isEmpty) {
      return;
    }
    final List<WorkRfiElementOption>? elements = await _guard(
      _source.fetchElements(
        contractId: detail.contract,
        structureId: detail.structure,
        structureType: detail.structureType,
        components: _selectedComponents,
      ),
      'Elements unavailable',
    );
    if (!mounted || elements == null) {
      return;
    }
    _elementOptions = elements;
    _selectedElements = _elementsForIds(
      _elementOptions,
      _splitCsvIds(detail.element),
    );
    if (_selectedElements.isEmpty && detail.element.trim().isEmpty) {
      return;
    }
    if (workRfiIsEarthworkOrBlanketing(detail.structureType)) {
      final WorkRfiEditActivities resolved = resolveWorkRfiEditActivities(
        options: <WorkRfiOption>[
          WorkRfiOption(id: detail.structureType, label: detail.structureType),
        ],
        activityList: detail.activityList,
        activityId: detail.activity,
        measurements: detail.measurements,
      );
      _selectedActivities = resolved.selected;
      _replaceRows(resolved.rows);
    } else {
      final List<WorkRfiActivityOption>? catalog = await _guard(
        _source.fetchActivities(
          contractId: detail.contract,
          structureId: detail.structure,
          structureType: detail.structureType,
          selections: workRfiComponentElementSelections(
            components: _selectedComponents,
            selectedElements: _selectedElements,
          ),
        ),
        'Activities unavailable',
      );
      if (!mounted || catalog == null) {
        return;
      }
      _activityCatalog = catalog;
      final List<WorkRfiOption> activityOptions = <WorkRfiOption>[
        for (final WorkRfiActivityOption option in catalog) option.toOption(),
      ];
      final WorkRfiEditActivities resolved = resolveWorkRfiEditActivities(
        options: activityOptions,
        activityList: detail.activityList,
        activityId: detail.activity,
        measurements: detail.measurements,
      );
      _selectedActivities = _activityNamesFromEditSelection(
        resolved.selected,
        catalog,
      );
      _replaceRows(_enrichEditRows(resolved.rows, catalog));
    }
    _descriptionIds = List<String>.from(detail.rfiDescriptionList);
    _enclosureIds = List<String>.from(detail.enclosuresList);
    await _refreshDescriptions(keep: detail.rfiDescriptionList);
  }

  Future<List<WorkRfiContractOption>> _contractsFor(String projectId) {
    final List<WorkRfiContractOption> local = workRfiContractsForProject(
      _catalog.contracts,
      projectId,
    );
    if (local.isNotEmpty) {
      return Future<List<WorkRfiContractOption>>.value(local);
    }
    if (_offlineCreate) {
      return OfflineRfiCreate.workContracts(ref.read, projectId);
    }
    return _source.fetchContracts(projectId);
  }

  Future<void> _selectProject(String id) async {
    if (id == _projectId) {
      return;
    }
    final int ticket = _bump();
    setState(() {
      _projectId = id;
      _clearContracts();
      _loadingContracts = true;
      _clearRepresentative();
    });
    final List<WorkRfiContractOption>? contracts = await _guard(
      _editing
          ? _contractsFor(id)
          : _offlineCreate
          ? OfflineRfiCreate.workContracts(ref.read, id)
          : _source.fetchContractNames(id),
      'Contracts unavailable',
    );
    if (!mounted || ticket != _cascade) {
      return;
    }
    setState(() {
      _loadingContracts = false;
      if (contracts != null) {
        _contracts = contracts;
      }
    });
  }

  Future<void> _selectContract(String id) async {
    if (id == _contractId) {
      return;
    }
    final int ticket = _bump();
    setState(() {
      _contractId = id;
      _clearStructureTypes();
      _loadingStructureTypes = true;
      _clearRepresentative();
    });
    unawaited(_loadRepresentatives());
    final List<WorkRfiOption>? options = await _guard(
      _offlineCreate
          ? OfflineRfiCreate.workStructureTypes(ref.read, id)
          : _source.fetchStructureTypes(id),
      'Structure types unavailable',
    );
    if (!mounted || ticket != _cascade) {
      return;
    }
    setState(() {
      _loadingStructureTypes = false;
      if (options != null) {
        _structureTypes = options;
      }
    });
  }

  Future<void> _selectStructureType(String id) async {
    if (id == _structureType) {
      return;
    }
    final int ticket = _bump();
    setState(() {
      _structureType = id;
      _clearStructures();
      _clearChainageFields();
      if (!_editing) {
        _applyCreateActivity(id);
      }
      _loadingStructures = true;
    });
    if (!_editing && _selectedActivities.isNotEmpty) {
      unawaited(_refreshDescriptions());
    }
    unawaited(_loadLayers(id));
    final List<WorkRfiOption>? options = await _guard(
      _offlineCreate
          ? OfflineRfiCreate.workStructures(
              ref.read,
              contractId: _contractId,
              structureType: id,
            )
          : _source.fetchStructures(contractId: _contractId, structureType: id),
      'Structures unavailable',
    );
    if (!mounted || ticket != _cascade) {
      return;
    }
    setState(() {
      _loadingStructures = false;
      if (options != null) {
        _structures = options;
      }
    });
  }

  Future<void> _selectStructure(String id) async {
    if (id == _structureId) {
      return;
    }
    final bool keepLocalActivity = _keepsLocalActivity;
    final int ticket = _bump(resetDescriptions: !keepLocalActivity);
    setState(() {
      _structureId = id;
      _clearComponents(preserveCreateActivity: keepLocalActivity);
      _loadingComponents = true;
    });
    final List<WorkRfiOption>? options = await _guard(
      _offlineCreate
          ? OfflineRfiCreate.workComponents(
              ref.read,
              contractId: _contractId,
              structureId: id,
              structureType: _structureType,
            )
          : _source.fetchComponents(
              contractId: _contractId,
              structureId: id,
              structureType: _structureType,
            ),
      'Components unavailable',
    );
    if (!mounted || ticket != _cascade) {
      return;
    }
    setState(() {
      _loadingComponents = false;
      if (options != null) {
        _componentOptions = options;
      }
    });
  }

  Future<void> _setComponents(List<WorkRfiOption> selected) async {
    if (_listsEqualById(_selectedComponents, selected)) {
      return;
    }
    final bool keepLocalActivity = _keepsLocalActivity;
    final int ticket = _bump(resetDescriptions: !keepLocalActivity);
    // Keep chips that still belong to remaining components after the catalog
    // refresh (do not wipe selected elements before filtering).
    final List<WorkRfiElementOption> previousSelected =
        List<WorkRfiElementOption>.from(_selectedElements);
    setState(() {
      _selectedComponents = selected;
      if (selected.isEmpty) {
        _clearElements(preserveCreateActivity: keepLocalActivity);
      } else {
        if (!keepLocalActivity) {
          _clearActivities();
          _loadingActivities = true;
        }
        _loadingElements = true;
      }
    });
    if (selected.isEmpty) {
      return;
    }
    final List<WorkRfiElementOption>? options = await _guard(
      _offlineCreate
          ? OfflineRfiCreate.workElements(
              ref.read,
              contractId: _contractId,
              structureId: _structureId,
              structureType: _structureType,
              components: selected,
            )
          : _source.fetchElements(
              contractId: _contractId,
              structureId: _structureId,
              structureType: _structureType,
              components: selected,
            ),
      'Elements unavailable',
    );
    if (!mounted || ticket != _cascade) {
      return;
    }
    final List<WorkRfiElementOption> catalog =
        options ?? <WorkRfiElementOption>[];
    final List<WorkRfiElementOption> kept = _filterSelectedElements(
      catalog,
      previousSelected,
    );
    setState(() {
      _loadingElements = false;
      _elementOptions = catalog;
      _selectedElements = kept;
      if (!keepLocalActivity) {
        _loadingActivities = true;
      }
    });
    // Components alone still post elementName:null pairs to the activities API.
    if (!keepLocalActivity) {
      await _reloadActivities(ticket: ticket);
    }
  }

  Future<void> _setElements(List<WorkRfiElementOption> selected) async {
    if (_listsEqualByElementKey(_selectedElements, selected)) {
      return;
    }
    if (_keepsLocalActivity) {
      setState(() => _selectedElements = selected);
      return;
    }
    final int ticket = _bump();
    setState(() {
      _selectedElements = selected;
      _clearActivities();
      _loadingActivities = true;
    });
    if (_selectedComponents.isEmpty) {
      if (!mounted || ticket != _cascade) {
        return;
      }
      setState(() {
        _loadingActivities = false;
        _activityCatalog = <WorkRfiActivityOption>[];
      });
      return;
    }
    // Empty elements still fetch with elementName:null for each component.
    await _reloadActivities(ticket: ticket);
  }

  Future<void> _reloadActivities({required int ticket}) async {
    final List<WorkRfiActivityOption>? catalog = await _guard(
      _offlineCreate
          ? OfflineRfiCreate.workActivities(
              ref.read,
              contractId: _contractId,
              structureId: _structureId,
              structureType: _structureType,
              selections: workRfiComponentElementSelections(
                components: _selectedComponents,
                selectedElements: _selectedElements,
              ),
            )
          : _source.fetchActivities(
              contractId: _contractId,
              structureId: _structureId,
              structureType: _structureType,
              selections: workRfiComponentElementSelections(
                components: _selectedComponents,
                selectedElements: _selectedElements,
              ),
            ),
      'Activities unavailable',
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _loadingActivities = false;
      if (ticket == _cascade) {
        _activityCatalog = catalog ?? <WorkRfiActivityOption>[];
      }
    });
  }

  Future<void> _pickComponents() async {
    final List<String>? picked = await _pickMany(
      title: 'Component',
      options: _componentOptions,
      selectedIds: <String>[
        for (final WorkRfiOption option in _selectedComponents) option.id,
      ],
      emptyMessage: 'No components',
    );
    if (picked == null || !mounted) {
      return;
    }
    await _setComponents(_optionsForIds(_componentOptions, picked));
  }

  Future<void> _pickElements() async {
    final List<WorkRfiOption> pickerOptions = <WorkRfiOption>[
      for (final WorkRfiElementOption option in _elementOptions)
        _elementPickerOption(option),
    ];
    final List<String>? picked = await _pickMany(
      title: 'Element',
      options: pickerOptions,
      selectedIds: <String>[
        for (final WorkRfiElementOption option in _selectedElements)
          _elementPickerKey(option),
      ],
      emptyMessage: 'No elements',
    );
    if (picked == null || !mounted) {
      return;
    }
    final Map<String, WorkRfiElementOption> byKey =
        <String, WorkRfiElementOption>{
          for (final WorkRfiElementOption option in _elementOptions)
            _elementPickerKey(option): option,
        };
    await _setElements(<WorkRfiElementOption>[
      for (final String key in picked)
        if (byKey[key] != null) byKey[key]!,
    ]);
  }

  Future<void> _setActivities(List<WorkRfiOption> selected) async {
    final List<WorkRfiMeasurementDraft> existing = <WorkRfiMeasurementDraft>[
      for (final _MeasureRow row in _rows) row.toDraft(),
    ];
    final List<String> names = <String>[
      for (final WorkRfiOption option in selected) option.id.trim(),
    ];
    final List<WorkRfiMeasurementDraft> drafts;
    if (_keepsLocalActivity) {
      drafts = workRfiRowsForSelectedActivityNames(
        catalog: <WorkRfiActivityOption>[
          for (final WorkRfiOption option in selected)
            WorkRfiActivityOption(id: option.id, label: option.label),
        ],
        selectedNames: names,
        existing: existing,
      );
    } else {
      drafts = workRfiRowsForSelectedActivityNames(
        catalog: _activityCatalog,
        selectedNames: names,
        existing: existing,
      );
    }
    setState(() {
      _selectedActivities = selected;
      _replaceRows(drafts);
    });
    await _refreshDescriptions();
  }

  Future<void> _refreshDescriptions({List<String>? keep}) async {
    final int ticket = ++_descriptionTicket;
    final List<String> names = <String>[];
    final Set<String> seen = <String>{};
    for (final WorkRfiOption option in _selectedActivities) {
      final String name = option.label.trim();
      if (name.isNotEmpty && seen.add(name)) {
        names.add(name);
      }
    }
    if (names.isEmpty) {
      if (!mounted || ticket != _descriptionTicket) {
        return;
      }
      setState(() {
        _descriptionOptions = <WorkRfiOption>[];
        _descriptionIds = <String>[];
        _loadingDescriptions = false;
        _clearEnclosures();
      });
      return;
    }
    setState(() => _loadingDescriptions = true);
    try {
      final List<WorkRfiOption> merged = _offlineCreate
          ? await OfflineRfiCreate.workDescriptions(ref.read, names)
          : await _source.fetchDescriptions(names);
      if (!mounted || ticket != _descriptionTicket) {
        return;
      }
      merged.sort(
        (WorkRfiOption a, WorkRfiOption b) => a.label.compareTo(b.label),
      );
      final List<String> wanted = keep ?? _descriptionIds;
      setState(() {
        _descriptionOptions = _dedupe(merged);
        _descriptionIds = <String>[
          for (final String id in wanted)
            if (merged.any((WorkRfiOption option) => option.id == id)) id,
        ];
        _loadingDescriptions = false;
      });
      await _refreshEnclosures();
    } on Object catch (error) {
      if (!mounted || ticket != _descriptionTicket) {
        return;
      }
      setState(() => _loadingDescriptions = false);
      await _showError('RFI descriptions unavailable', error);
    }
  }

  Future<void> _refreshEnclosures() async {
    final int ticket = ++_enclosureTicket;
    final List<String> labels = <String>[];
    final Set<String> seen = <String>{};
    for (final String id in _descriptionIds) {
      final String? label = _knownLabel(_descriptionOptions, id);
      if (label != null && label.isNotEmpty && seen.add(label)) {
        labels.add(label);
      }
    }
    if (labels.isEmpty) {
      if (!mounted || ticket != _enclosureTicket) {
        return;
      }
      setState(_clearEnclosures);
      return;
    }
    setState(() => _loadingEnclosures = true);
    try {
      final List<WorkRfiOption> merged = _offlineCreate
          ? await OfflineRfiCreate.workEnclosures(ref.read, labels)
          : await _source.fetchEnclosures(labels);
      if (!mounted || ticket != _enclosureTicket) {
        return;
      }
      setState(() {
        _enclosureOptions = _dedupe(merged);
        _enclosureIds = <String>[
          for (final String id in _enclosureIds)
            if (merged.any((WorkRfiOption option) => option.id == id)) id,
        ];
        _loadingEnclosures = false;
      });
    } on Object catch (error) {
      if (!mounted || ticket != _enclosureTicket) {
        return;
      }
      setState(() => _loadingEnclosures = false);
      await _showError('Enclosures unavailable', error);
    }
  }

  Future<void> _submit() async {
    final WorkRfiSubmitDraft draft = _draft();
    final String? missing = workRfiValidationMessage(draft);
    if (missing != null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Missing details',
        message: missing,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final Map<String, dynamic> body = buildWorkRfiPayload(draft);
      final int? id = widget.rfiId;
      if (id == null && _offlineCreate) {
        await OfflineRfiCreate.saveDraft(
          read: ref.read,
          module: OfflineModules.draftWorkCreate,
          body: body,
          list: <String, dynamic>{
            'rfiCategory': 'WORK',
            'projectName': _optionLabel(_projects, _projectId) ?? _projectId,
            'contractName': _contractLabel(_contractId) ?? _contractId,
            'contractId': _contractId,
            'structure':
                _optionLabel(_structures, _structureId) ?? _structureId,
            'structureType':
                _optionLabel(_structureTypes, _structureType) ?? _structureType,
            'element': <String>[
              for (final WorkRfiElementOption option in _selectedElements)
                option.label,
            ].join(', '),
            'nameOfRepresentative': _representativeName,
            'dateOfSubmission': draft.dateOfSubmission,
            'dateOfInspection': draft.dateOfInspection,
            'timeOfInspection': draft.timeOfInspection,
            'rfiDescription': draft.description,
          },
        );
      } else if (id == null) {
        await _source.create(body);
      } else {
        await _source.update(id, body);
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _submitting = false);
      await _showError(_editing ? 'Update failed' : 'Create failed', error);
    }
  }

  WorkRfiSubmitDraft _draft() {
    final List<String> componentIds = <String>[
      for (final WorkRfiOption option in _selectedComponents) option.id,
    ];
    final List<String> elementIds = <String>[
      for (final WorkRfiElementOption option in _selectedElements) option.id,
    ];
    return WorkRfiSubmitDraft(
      project: _projectId,
      contract: _contractId,
      structureType: _structureType,
      structure: _structureId,
      structureName: _optionLabel(_structures, _structureId) ?? '',
      component: componentIds.join(','),
      element: elementIds.join(','),
      componentIds: componentIds,
      elementIds: elementIds,
      activities: <WorkRfiMeasurementDraft>[
        for (final _MeasureRow row in _rows) row.toDraft(),
      ],
      descriptionIds: _descriptionIds,
      rfiRequired: _rfiRequired,
      typeOfRfi: _typeOfRfi,
      contractorRepresentative: _representativeId,
      progressDate: _progressDate == null
          ? ''
          : workRfiFormatApiDate(_progressDate!),
      dateOfSubmission: _submissionDate == null
          ? ''
          : workRfiFormatApiDate(_submissionDate!),
      timeOfInspection: _inspectionTime == null
          ? ''
          : _apiTime(_inspectionTime!),
      dateOfInspection: _inspectionDate == null
          ? ''
          : workRfiFormatApiDate(_inspectionDate!),
      enclosureIds: _enclosureIds,
      description: _description.text.trim(),
      chainageFrom: _chainageFrom.text,
      chainageTo: _chainageTo.text,
      layer: _layerId,
      today: _today(),
      originalTypeOfRfi: _originalTypeOfRfi,
      originalDateOfInspection: _originalDateOfInspection,
      editing: _editing,
      action: _editing ? _action : workRfiFixedAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.readOnly
                ? _titleWithCode('View Works RFI')
                : _editing
                ? _titleWithCode('Edit Works RFI')
                : 'Create Works RFI',
          ),
        ),
        body: Column(
          children: <Widget>[
            RfiContentLoader(loading: _busy),
            Expanded(
              child: _ready
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      children: <Widget>[
                        if (!_editing)
                          const OfflineAsOfLine(module: 'rfi_create'),
                        _locationCard(),
                        _activityCard(),
                        _measurementCard(),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            if (_ready && !widget.readOnly) _actions(),
          ],
        ),
      ),
    );
  }

  Widget _locationCard() {
    final bool chainage = workRfiShowsChainage(_structureType);
    return _section(
      title: 'LOCATION',
      children: <Widget>[
        _labeled(
          'Project',
          child: _selectBox(
            hint: 'Select...',
            value: _optionLabel(_projects, _projectId),
            enabled: !_fixedOnEdit,
            onTap: () => _pickSingle(
              title: 'Project',
              options: _projects,
              selectedId: _projectId,
              emptyMessage: 'No projects',
              onPicked: _selectProject,
            ),
          ),
        ),
        _labeled(
          'Contract',
          child: _selectBox(
            hint: 'Select...',
            value: _contractLabel(_contractId),
            enabled: _projectId.isNotEmpty && !_fixedOnEdit,
            onTap: () => _pickSingle(
              title: 'Contract',
              options: <WorkRfiOption>[
                for (final WorkRfiContractOption contract in _contracts)
                  contract.toOption(),
              ],
              selectedId: _contractId,
              emptyMessage: 'No contracts',
              onPicked: _selectContract,
            ),
          ),
        ),
        _labeled(
          'Structure Type',
          child: _selectBox(
            hint: 'Select...',
            value: _optionLabel(_structureTypes, _structureType),
            enabled: _contractId.isNotEmpty && !_fixedOnEdit,
            onTap: () => _pickSingle(
              title: 'Structure Type',
              options: _structureTypes,
              selectedId: _structureType,
              emptyMessage: 'No structure types',
              onPicked: _selectStructureType,
            ),
          ),
        ),
        _labeled(
          'Structure',
          child: _selectBox(
            key: WorkRfiFormPage.structureFieldKey,
            hint: 'Select...',
            value: _optionLabel(_structures, _structureId),
            enabled: _structureType.isNotEmpty && !_fixedOnEdit,
            onTap: () => _pickSingle(
              title: 'Structure',
              options: _structures,
              selectedId: _structureId,
              emptyMessage: 'No structures',
              onPicked: _selectStructure,
            ),
          ),
        ),
        _labeled(
          'Component',
          child: _multiBox(
            key: WorkRfiFormPage.componentFieldKey,
            hint: 'Select component(s)...',
            selected: _selectedComponents,
            enabled: _structureId.isNotEmpty && !_locked,
            onTap: _pickComponents,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setComponents(
                  _selectedComponents
                      .where((WorkRfiOption item) => item.id != option.id)
                      .toList(growable: false),
                ),
              );
            },
            onClear: _selectedComponents.isEmpty
                ? null
                : () => unawaited(_setComponents(const <WorkRfiOption>[])),
          ),
        ),
        _labeled(
          'Element',
          child: _multiBox(
            key: WorkRfiFormPage.elementFieldKey,
            hint: 'Select element(s)...',
            selected: <WorkRfiOption>[
              for (final WorkRfiElementOption option in _selectedElements)
                _elementPickerOption(option),
            ],
            enabled: _selectedComponents.isNotEmpty && !_locked,
            onTap: _pickElements,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setElements(
                  _selectedElements
                      .where(
                        (WorkRfiElementOption item) =>
                            _elementPickerKey(item) != option.id,
                      )
                      .toList(growable: false),
                ),
              );
            },
            onClear: _selectedElements.isEmpty
                ? null
                : () => unawaited(_setElements(const <WorkRfiElementOption>[])),
          ),
        ),
        if (chainage) _chainageGroup(),
      ],
    );
  }

  Widget _chainageGroup() {
    final bool showLayer = workRfiShowsLayer(_structureType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _labeled(
                'Chainage From',
                error: _chainageFromError,
                child: _WorkRfiTextField(
                  controller: _chainageFrom,
                  hint: 'e.g. 12+500',
                  enabled: !_locked,
                  keyboardType: TextInputType.text,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+.]')),
                  ],
                  onChanged: (_) => _onChainageChanged(),
                  onUnfocus: () =>
                      _alertChainage('Chainage From', _chainageFrom.text),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _labeled(
                'Chainage To',
                error: _chainageToError,
                child: _WorkRfiTextField(
                  controller: _chainageTo,
                  hint: 'e.g. 13+000',
                  enabled: !_locked,
                  keyboardType: TextInputType.text,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+.]')),
                  ],
                  onChanged: (_) => _onChainageChanged(),
                  onUnfocus: () =>
                      _alertChainage('Chainage To', _chainageTo.text),
                ),
              ),
            ),
            if (showLayer) ...<Widget>[
              const SizedBox(width: 8),
              Expanded(
                child: _labeled(
                  'Layer',
                  child: _selectBox(
                    key: WorkRfiFormPage.layerFieldKey,
                    hint: 'Select Layer...',
                    value: _optionLabel(_layers, _layerId),
                    enabled: _layers.isNotEmpty && !_locked,
                    onTap: () => _pickSingle(
                      title: 'Layer',
                      options: _layers,
                      selectedId: _layerId,
                      emptyMessage: 'No layers',
                      onPicked: (String id) async {
                        setState(() => _layerId = id);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '* $workRfiChainageRule',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _activityCard() {
    if (!_editing) {
      return _createActivityCard();
    }
    final bool yes = _rfiRequired == 'Yes';
    final bool no = _rfiRequired == 'No';
    return _section(
      title: 'ACTIVITY & DESCRIPTION',
      badge: _selectedActivities.isEmpty
          ? null
          : _countBadge(_selectedActivities.length),
      children: <Widget>[
        _labeled(
          'Activity',
          child: _multiBox(
            key: WorkRfiFormPage.activityFieldKey,
            hint: 'Select activities...',
            selected: _selectedActivities,
            enabled:
                _selectedComponents.isNotEmpty &&
                !_loadingActivities &&
                !_locked,
            onTap: _pickActivities,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setActivities(
                  _selectedActivities
                      .where((WorkRfiOption item) => item.id != option.id)
                      .toList(growable: false),
                ),
              );
            },
            onClear: _selectedActivities.isEmpty
                ? null
                : () => unawaited(_setActivities(const <WorkRfiOption>[])),
          ),
        ),
        _labeled(
          'RFI Description',
          child: _multiBox(
            key: WorkRfiFormPage.descriptionFieldKey,
            hint: 'Select RFI description(s)...',
            selected: _optionsFor(_descriptionOptions, _descriptionIds),
            enabled: _selectedActivities.isNotEmpty && !_locked,
            onTap: _pickDescriptions,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setDescriptions(
                  _descriptionIds
                      .where((String id) => id != option.id)
                      .toList(growable: false),
                ),
              );
            },
            onClear: _descriptionIds.isEmpty
                ? null
                : () => unawaited(_setDescriptions(const <String>[])),
          ),
        ),
        _labeled('RFI Required', child: _requiredRadio()),
        if (yes) ...<Widget>[
          _labeled(
            'Action',
            child: _selectBox(
              hint: workRfiDefaultEditAction,
              value: _optionLabel(workRfiEditActions, _action) ?? _action,
              enabled: !_locked,
              onTap: _pickAction,
            ),
          ),
          _labeled(
            'Type of RFI',
            child: _selectBox(
              hint: 'Select...',
              value: _typeOfRfi.isEmpty ? null : _typeOfRfi,
              enabled: !_fixedOnEdit,
              onTap: _pickTypeOfRfi,
            ),
          ),
          _labeled(
            "Name of Contractor's Representative",
            child: _selectBox(
              hint: 'Select...',
              value: _optionLabel(_representatives, _representativeId),
              enabled: !_representativeLocked,
              onTap: _pickRepresentative,
            ),
          ),
          _labeled(
            'Date of Submission of RFI',
            child: _iconBox(
              text: _submissionDate == null
                  ? null
                  : workRfiFormatDisplayDate(_submissionDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: false,
              onTap: null,
            ),
          ),
          _labeled(
            'Time of Inspection',
            child: _iconBox(
              text: _inspectionTime == null
                  ? null
                  : workRfiDisplayTime(_apiTime(_inspectionTime!)),
              hint: '--:-- --',
              icon: Icons.schedule_rounded,
              enabled: !_scheduleLocked,
              onTap: _pickTime,
            ),
          ),
          _labeled(
            'Date of Inspection',
            child: _iconBox(
              text: _inspectionDate == null
                  ? null
                  : workRfiFormatDisplayDate(_inspectionDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: !_scheduleLocked,
              onTap: _pickInspectionDate,
            ),
          ),
          _labeled(
            'Enclosures',
            child: _multiBox(
              hint: 'Select...',
              selected: _optionsFor(_enclosureOptions, _enclosureIds),
              enabled: _descriptionIds.isNotEmpty && !_locked,
              onTap: _pickEnclosures,
              onRemove: (WorkRfiOption option) {
                unawaited(
                  _setEnclosures(
                    _enclosureIds
                        .where((String id) => id != option.id)
                        .toList(growable: false),
                  ),
                );
              },
              onClear: _enclosureIds.isEmpty
                  ? null
                  : () => unawaited(_setEnclosures(const <String>[])),
            ),
          ),
        ],
        if (no)
          _labeled(
            'Progress Date',
            child: _iconBox(
              text: _progressDate == null
                  ? null
                  : workRfiFormatDisplayDate(_progressDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: !_locked,
              onTap: () => _pickDate(
                current: _progressDate,
                onPicked: (DateTime date) =>
                    setState(() => _progressDate = date),
              ),
            ),
          ),
        _labeled(
          'Description',
          required: false,
          child: _WorkRfiTextField(
            controller: _description,
            hint: 'Add Description',
            enabled: !_locked,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
          ),
        ),
      ],
    );
  }

  Widget _createActivityCard() {
    final bool localActivity = workRfiIsEarthworkOrBlanketing(_structureType);
    final bool yes = _rfiRequired == 'Yes';
    final bool no = _rfiRequired == 'No';
    final bool activityChosen = _selectedActivities.isNotEmpty;
    return _section(
      title: 'ACTIVITY & DESCRIPTION',
      badge: activityChosen ? _countBadge(_selectedActivities.length) : null,
      children: <Widget>[
        _labeled(
          'Activity',
          child: _multiBox(
            key: WorkRfiFormPage.activityFieldKey,
            hint: 'Select activities...',
            selected: _selectedActivities,
            enabled:
                (localActivity
                    ? activityChosen || _activityNameOptions.isNotEmpty
                    : _selectedComponents.isNotEmpty && !_loadingActivities) &&
                !_locked,
            onTap: _pickActivities,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setActivities(
                  _selectedActivities
                      .where((WorkRfiOption item) => item.id != option.id)
                      .toList(growable: false),
                ),
              );
            },
            onClear: _selectedActivities.isEmpty
                ? null
                : () => unawaited(_setActivities(const <WorkRfiOption>[])),
          ),
        ),
        _labeled(
          'RFI Description',
          child: _multiBox(
            key: WorkRfiFormPage.descriptionFieldKey,
            hint: 'Select RFI description(s)...',
            selected: _optionsFor(_descriptionOptions, _descriptionIds),
            enabled: _descriptionOptions.isNotEmpty && !_locked,
            onTap: _descriptionOptions.isEmpty ? null : _pickDescriptions,
            onRemove: (WorkRfiOption option) {
              unawaited(
                _setDescriptions(
                  _descriptionIds
                      .where((String id) => id != option.id)
                      .toList(growable: false),
                ),
              );
            },
            onClear: _descriptionIds.isEmpty
                ? null
                : () => unawaited(_setDescriptions(const <String>[])),
          ),
        ),
        _labeled('RFI Required', child: _requiredRadio()),
        if (yes) ...<Widget>[
          _labeled(
            'Action',
            child: _selectBox(
              hint: workRfiFixedAction,
              value: workRfiFixedAction,
              enabled: false,
              onTap: null,
            ),
          ),
          _labeled(
            'Type of RFI',
            child: _selectBox(
              hint: 'Select...',
              value: _typeOfRfi.isEmpty ? null : _typeOfRfi,
              enabled: !_locked,
              onTap: _pickTypeOfRfi,
            ),
          ),
          _labeled(
            "Name of Contractor's Representative",
            child: _selectBox(
              hint: 'Select...',
              value: _optionLabel(_representatives, _representativeId),
              enabled: !_locked,
              onTap: _pickRepresentative,
            ),
          ),
          _labeled(
            'Time of Inspection',
            child: _iconBox(
              text: _inspectionTime == null
                  ? null
                  : workRfiDisplayTime(_apiTime(_inspectionTime!)),
              hint: '--:-- --',
              icon: Icons.schedule_rounded,
              enabled: !_locked,
              onTap: _pickTime,
            ),
          ),
          _labeled(
            'Date of Inspection',
            child: _iconBox(
              text: _inspectionDate == null
                  ? null
                  : workRfiFormatDisplayDate(_inspectionDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: !_locked,
              onTap: _pickInspectionDate,
            ),
          ),
          _labeled(
            'Date of Submission of RFI',
            child: _iconBox(
              text: _submissionDate == null
                  ? null
                  : workRfiFormatDisplayDate(_submissionDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: false,
              onTap: null,
            ),
          ),
          _labeled(
            'Enclosures',
            child: _multiBox(
              hint: 'Select...',
              selected: _optionsFor(_enclosureOptions, _enclosureIds),
              enabled: _descriptionIds.isNotEmpty && !_locked,
              onTap: _pickEnclosures,
              onRemove: (WorkRfiOption option) {
                unawaited(
                  _setEnclosures(
                    _enclosureIds
                        .where((String id) => id != option.id)
                        .toList(growable: false),
                  ),
                );
              },
              onClear: _enclosureIds.isEmpty
                  ? null
                  : () => unawaited(_setEnclosures(const <String>[])),
            ),
          ),
        ],
        if (no)
          _labeled(
            'Progress Date',
            child: _iconBox(
              text: _progressDate == null
                  ? null
                  : workRfiFormatDisplayDate(_progressDate!),
              hint: 'dd/mm/yyyy',
              icon: Icons.calendar_today_outlined,
              enabled: !_locked,
              onTap: () => _pickDate(
                current: _progressDate,
                onPicked: (DateTime date) =>
                    setState(() => _progressDate = date),
              ),
            ),
          ),
        _labeled(
          'Description',
          required: false,
          child: _WorkRfiTextField(
            controller: _description,
            hint: 'Add Description',
            enabled: !_locked,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
          ),
        ),
      ],
    );
  }

  Widget _measurementCard() {
    return _section(
      title: 'MEASUREMENT',
      children: <Widget>[_measurementTable()],
    );
  }

  Widget _measurementTable() {
    const double headerHeight = 48;
    const double rowHeight = 68;
    final double width = _measureWidths.fold<double>(
      0,
      (double total, double value) => total + value,
    );
    final double bodyHeight = _rows.isEmpty ? 0 : _rows.length * rowHeight;
    final Color outline = Theme.of(context).colorScheme.outlineVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: outline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Column(
          children: <Widget>[
            SizedBox(
              height: headerHeight + bodyHeight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: <Widget>[
                      _measureHeader(),
                      for (var i = 0; i < _rows.length; i++)
                        _measureDataRow(_rows[i], i),
                    ],
                  ),
                ),
              ),
            ),
            if (_rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                child: Text(
                  'Select one or more activities above — one measurement row will be created for each activity',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _measureHeader() {
    return ColoredBox(
      color: AppTheme.brandPrimary,
      child: SizedBox(
        height: 48,
        child: Row(
          children: <Widget>[
            for (var i = 0; i < _measureLabels.length; i++)
              SizedBox(
                width: _measureWidths[i],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: i == 0 ? Alignment.center : Alignment.centerLeft,
                    child: Text(
                      _measureLabels[i],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _rowComponentLabel(_MeasureRow row) {
    final String raw = row.component.trim();
    if (raw.isEmpty) {
      return '';
    }
    for (final WorkRfiOption option in <WorkRfiOption>[
      ..._selectedComponents,
      ..._componentOptions,
    ]) {
      if (option.id == raw || option.label == raw) {
        return option.label.isEmpty ? option.id : option.label;
      }
    }
    return raw;
  }

  String _rowElementLabel(_MeasureRow row) {
    final String raw = row.element.trim();
    if (raw.isEmpty) {
      return '';
    }
    for (final WorkRfiElementOption option in <WorkRfiElementOption>[
      ..._selectedElements,
      ..._elementOptions,
    ]) {
      if (option.id == raw || option.label == raw) {
        return option.label.isEmpty ? option.id : option.label;
      }
    }
    return raw;
  }

  Widget _measureText(String text, {bool faded = false}) {
    final Color? color = faded
        ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45)
        : null;
    return Text(
      text.isEmpty ? '—' : text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: color == null ? null : TextStyle(color: color),
    );
  }

  Widget _measureDataRow(_MeasureRow row, int index) {
    final WorkRfiMeasureFields fields = workRfiFieldsFor(row.measurementType);
    final List<String> units = workRfiUnitsFor(row.measurementType);
    final bool fadePeer =
        index > 0 && _rows[index - 1].groupKey == row.groupKey;
    final Color mark = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF9DC0F0)
        : AppTheme.brandPrimary;
    return SizedBox(
      height: 68,
      child: Row(
        children: <Widget>[
          _fixedCell(0, Center(child: Text('${index + 1}'))),
          _fixedCell(1, _measureText(_rowComponentLabel(row), faded: fadePeer)),
          _fixedCell(2, _measureText(_rowElementLabel(row), faded: fadePeer)),
          _fixedCell(
            3,
            Text(
              row.activityName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: fadePeer
                    ? Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.45)
                    : null,
              ),
            ),
          ),
          _fixedCell(
            4,
            Row(
              children: <Widget>[
                Expanded(
                  child: _WorkRfiTextField(
                    controller: row.description,
                    hint: 'Description',
                    enabled: !_locked,
                    dense: true,
                    radius: 8,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  tooltip: 'Add row',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  onPressed: _locked ? null : () => _addSiblingRow(row, index),
                  icon: Icon(Icons.add_circle_outline_rounded, color: mark),
                ),
              ],
            ),
          ),
          _fixedCell(
            5,
            _tablePicker(
              text: row.measurementType,
              hint: 'Select',
              onTap: _locked ? null : () => _pickMeasureType(row),
            ),
          ),
          _fixedCell(
            6,
            _tablePicker(
              text: row.units,
              hint: 'Select',
              onTap: _locked || units.isEmpty
                  ? null
                  : () => _pickMeasureUnits(row, units),
            ),
          ),
          _fixedCell(7, _numberCell(row.length, enabled: fields.length)),
          _fixedCell(8, _numberCell(row.breadth, enabled: fields.breadth)),
          _fixedCell(9, _numberCell(row.height, enabled: fields.height)),
          _fixedCell(10, _numberCell(row.weight, enabled: fields.weight)),
          _fixedCell(11, _numberCell(row.no, enabled: fields.no)),
          _fixedCell(12, _totalCell(row)),
          SizedBox(
            width: _measureWidths[13],
            child: IconButton(
              tooltip: 'Remove',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              onPressed: _locked ? null : () => _removeMeasureRow(row, index),
              icon: Icon(
                Icons.close_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addSiblingRow(_MeasureRow row, int index) {
    final List<WorkRfiMeasurementDraft> siblings = <WorkRfiMeasurementDraft>[
      for (final _MeasureRow sibling in _rows)
        if (sibling.activityId == row.activityId &&
            sibling.component == row.component &&
            sibling.element == row.element)
          sibling.toDraft(),
    ];
    final String key = workRfiNextMeasurementKey(
      activityId: row.activityId,
      siblings: siblings,
    );
    setState(() {
      _rows.insert(
        index + 1,
        _MeasureRow(
          WorkRfiMeasurementDraft(
            activityId: row.activityId,
            activityName: row.activityName,
            key: key,
            component: row.component,
            element: row.element,
          ),
        ),
      );
    });
  }

  void _removeMeasureRow(_MeasureRow row, int index) {
    final String activityName = row.activityName;
    final List<_MeasureRow> next = <_MeasureRow>[..._rows]..removeAt(index);
    final bool stillHasName = next.any(
      (_MeasureRow item) => item.activityName == activityName,
    );
    List<WorkRfiOption> activities = _selectedActivities;
    if (!stillHasName) {
      activities = _selectedActivities
          .where((WorkRfiOption option) => option.id != activityName)
          .toList(growable: false);
    }
    setState(() {
      _rows = next;
      _selectedActivities = activities;
    });
    _dropRows(<_MeasureRow>[row]);
    if (!stillHasName) {
      unawaited(_refreshDescriptions());
    }
  }

  Widget _fixedCell(int index, Widget child) {
    return SizedBox(
      width: _measureWidths[index],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: child,
      ),
    );
  }

  Widget _tablePicker({
    required String text,
    required String hint,
    required Future<void> Function()? onTap,
  }) {
    final bool hasValue = text.isNotEmpty;
    return _WorkRfiBox(
      enabled: onTap != null,
      selected: hasValue,
      onTap: onTap,
      radius: 8,
      minHeight: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        hasValue ? text : hint,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          color: _fieldText(
            context,
            enabled: onTap != null,
            hasValue: hasValue,
          ),
          fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _numberCell(
    TextEditingController controller, {
    required bool enabled,
  }) {
    if (!enabled) {
      final _FieldTone tone = _fieldTone(
        context,
        enabled: false,
        focused: false,
        selected: false,
      );
      return Container(
        height: 40,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: tone.fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tone.border, width: tone.width),
        ),
        child: Text(
          '—',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: tone.foreground,
          ),
        ),
      );
    }
    return _WorkRfiTextField(
      controller: controller,
      enabled: !_locked,
      dense: true,
      radius: 8,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _totalCell(_MeasureRow row) {
    if (workRfiFieldsFor(row.measurementType).totalQty) {
      // Percent: Total Qty is typed, like the web form.
      return _numberCell(row.totalQty, enabled: true);
    }
    final num? total = workRfiTotalQty(
      measurementType: row.measurementType,
      length: row.length.text,
      breadth: row.breadth.text,
      height: row.height.text,
      weight: row.weight.text,
      no: row.no.text,
    );
    // Computed / read-only — use disabled tone so it doesn't look editable.
    final _FieldTone tone = _fieldTone(
      context,
      enabled: false,
      focused: false,
      selected: false,
    );
    final bool hasValue = total != null;
    return Container(
      height: 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.border, width: tone.width),
      ),
      child: Text(
        hasValue ? '$total' : '—',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: hasValue
              ? _valueColor(context).withValues(alpha: 0.82)
              : tone.foreground,
        ),
      ),
    );
  }

  Widget _actions() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            OutlinedButton(
              onPressed: _submitting ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 40)),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size(96, 40),
                backgroundColor: AppTheme.brandPrimary,
                foregroundColor: Colors.white,
              ),
              child: Text(_editing ? 'Save Changes' : 'Create'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    Widget? badge,
    required List<Widget> children,
  }) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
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
              Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              if (badge != null) ...<Widget>[const SizedBox(width: 8), badge],
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _countBadge(int count) {
    final Color color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count selected',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _labeled(
    String label, {
    bool required = true,
    String? error,
    required Widget child,
  }) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text.rich(
            TextSpan(
              text: label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: palette.mutedText,
                fontWeight: FontWeight.w700,
              ),
              children: required
                  ? const <InlineSpan>[
                      TextSpan(
                        text: ' *',
                        style: TextStyle(color: Color(0xFFDC2626)),
                      ),
                    ]
                  : const <InlineSpan>[],
            ),
          ),
          const SizedBox(height: 6),
          child,
          if (error != null && error.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              error,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _selectBox({
    Key? key,
    required String hint,
    required String? value,
    required bool enabled,
    required Future<void> Function()? onTap,
  }) {
    final bool hasValue = value != null && value.isNotEmpty;
    return _WorkRfiBox(
      key: key,
      enabled: enabled,
      selected: hasValue,
      onTap: onTap,
      child: Text(
        hasValue ? value : hint,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _fieldText(context, enabled: enabled, hasValue: hasValue),
          fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _multiBox({
    Key? key,
    required String hint,
    required List<WorkRfiOption> selected,
    required bool enabled,
    required Future<void> Function()? onTap,
    required ValueChanged<WorkRfiOption> onRemove,
    required VoidCallback? onClear,
  }) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color chipFill = dark
        ? const Color(0xFF9DC0F0)
        : AppTheme.brandPrimary;
    final Color chipText = dark ? const Color(0xFF071422) : Colors.white;
    return _WorkRfiBox(
      key: key,
      enabled: enabled,
      selected: selected.isNotEmpty,
      onTap: onTap,
      onClear: onClear,
      child: selected.isEmpty
          ? Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _fieldText(context, enabled: enabled, hasValue: false),
                fontWeight: FontWeight.w500,
              ),
            )
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final WorkRfiOption option in selected)
                  Chip(
                    label: Text(option.label),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: chipFill,
                    side: BorderSide(color: chipFill, width: 1.5),
                    labelStyle: TextStyle(
                      color: chipText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    deleteIconColor: chipText,
                    deleteIcon: const Icon(Icons.close_rounded, size: 16),
                    onDeleted: enabled ? () => onRemove(option) : null,
                  ),
              ],
            ),
    );
  }

  Widget _iconBox({
    required String? text,
    required String hint,
    required IconData icon,
    required bool enabled,
    required Future<void> Function()? onTap,
  }) {
    final bool hasValue = text != null && text.isNotEmpty;
    return _WorkRfiBox(
      enabled: enabled,
      selected: hasValue,
      onTap: onTap,
      trailing: Icon(icon, size: 18),
      child: Text(
        hasValue ? text : hint,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _fieldText(context, enabled: enabled, hasValue: hasValue),
          fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _requiredRadio() {
    final bool chosen = _rfiRequired == 'Yes' || _rfiRequired == 'No';
    final _FieldTone tone = _fieldTone(
      context,
      enabled: !_fixedOnEdit,
      focused: false,
      selected: chosen,
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tone.fill,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: tone.border, width: tone.width),
        ),
        child: RadioGroup<String>(
          groupValue: _rfiRequired.isEmpty ? null : _rfiRequired,
          onChanged: _fixedOnEdit ? (_) {} : _setRfiRequired,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _radioChoice('Yes'),
              _radioChoice('No'),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _radioChoice(String value) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool selected = _rfiRequired == value;
    final Color mark = dark ? const Color(0xFF9DC0F0) : AppTheme.brandPrimary;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? mark.withValues(alpha: dark ? 0.22 : 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? mark : Colors.transparent,
            width: selected ? 1.5 : 0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Radio<String>(
              value: value,
              enabled: !_fixedOnEdit,
              visualDensity: VisualDensity.compact,
              fillColor: WidgetStateProperty.resolveWith((
                Set<WidgetState> states,
              ) {
                if (states.contains(WidgetState.selected)) {
                  return mark;
                }
                return dark ? const Color(0xFFB7C7DC) : const Color(0xFF64748B);
              }),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? mark : _valueColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickActivities() async {
    final List<WorkRfiOption> options = _activityNameOptions;
    final List<String>? picked = await _pickMany(
      title: 'Activity',
      options: options,
      selectedIds: <String>[
        for (final WorkRfiOption option in _selectedActivities) option.id,
      ],
      emptyMessage: 'No activities',
    );
    if (picked == null || !mounted) {
      return;
    }
    final Map<String, WorkRfiOption> byId = <String, WorkRfiOption>{
      for (final WorkRfiOption option in options) option.id: option,
    };
    final List<WorkRfiOption> next = <WorkRfiOption>[];
    final Set<String> seen = <String>{};
    for (final WorkRfiOption option in _selectedActivities) {
      if (picked.contains(option.id) && seen.add(option.id)) {
        next.add(byId[option.id] ?? option);
      }
    }
    for (final String id in picked) {
      final WorkRfiOption? option = byId[id];
      if (option != null && seen.add(id)) {
        next.add(option);
      }
    }
    await _setActivities(next);
  }

  Future<void> _pickDescriptions() async {
    final List<String>? picked = await _pickMany(
      title: 'RFI Description',
      options: _descriptionOptions,
      selectedIds: _descriptionIds,
      emptyMessage: 'No descriptions',
    );
    if (picked == null || !mounted) {
      return;
    }
    await _setDescriptions(picked);
  }

  Future<void> _setDescriptions(List<String> ids) async {
    setState(() => _descriptionIds = ids);
    await _refreshEnclosures();
  }

  Future<void> _pickEnclosures() async {
    final List<String>? picked = await _pickMany(
      title: 'Enclosures',
      options: _enclosureOptions,
      selectedIds: _enclosureIds,
      emptyMessage: 'No enclosures',
    );
    if (picked == null || !mounted) {
      return;
    }
    await _setEnclosures(picked);
  }

  Future<void> _setEnclosures(List<String> ids) async {
    setState(() => _enclosureIds = ids);
  }

  /// Switching back to Update puts the saved representative and schedule
  /// back, so only the field the chosen Action is about can change.
  Future<void> _pickAction() async {
    final String? picked = await _pickOne(
      title: 'Action',
      options: workRfiEditActions,
      selectedId: _action,
      emptyMessage: 'No actions',
    );
    if (picked == null || picked == _action || !mounted) {
      return;
    }
    final WorkRfiDetail? saved = _savedDetail;
    setState(() {
      _action = picked;
      if (saved == null) {
        return;
      }
      if (!workRfiActionUnlocksRepresentative(picked)) {
        _representativeId = saved.userIdOfRepresentative;
        _representativeName = saved.nameOfRepresentative;
      }
      if (!workRfiActionUnlocksSchedule(picked)) {
        _inspectionDate = parseWorkRfiDate(saved.dateOfInspection);
        _inspectionTime = _timeOf(saved.timeOfInspection);
      }
    });
  }

  Future<void> _pickTypeOfRfi() async {
    final List<WorkRfiOption> options =
        _typeOfRfi.isNotEmpty &&
            workRfiTypeOptions.every(
              (WorkRfiOption option) => option.id != _typeOfRfi,
            )
        ? <WorkRfiOption>[
            WorkRfiOption(id: _typeOfRfi, label: _typeOfRfi),
            ...workRfiTypeOptions,
          ]
        : workRfiTypeOptions;
    final String? picked = await _pickOne(
      title: 'Type of RFI',
      options: options,
      selectedId: _typeOfRfi,
      emptyMessage: 'No types',
    );
    if (picked == null || !mounted) {
      return;
    }
    final DateTime? previousDate = _inspectionDate;
    final DateTime? keptDate = workRfiInspectionDateAfterTypeChange(
      newType: picked,
      current: previousDate,
      today: _today(),
    );
    final bool cleared = previousDate != null && keptDate == null;
    setState(() {
      _typeOfRfi = picked;
      _inspectionDate = keptDate;
    });
    if (cleared) {
      final String rule =
          workRfiInspectionDateRuleError(
            typeOfRfi: picked,
            date: previousDate,
            today: _today(),
          ) ??
          'The chosen Date of Inspection does not fit this Type of RFI.';
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Date of Inspection cleared',
        message: '$rule Please choose the date again.',
      );
    }
  }

  Future<void> _pickInspectionDate() async {
    final DateTime today = _today();
    final DateTime? earliest = workRfiEarliestInspectionDate(
      typeOfRfi: _typeOfRfi,
      today: today,
    );
    if (earliest == null) {
      await AppDialog.show(
        context,
        variant: AppDialogVariant.warning,
        title: 'Type of RFI',
        message: workRfiChooseTypeFirstMessage,
      );
      return;
    }
    final DateTime? current = _inspectionDate;
    // An unchanged saved past date on edit may sit before firstDate; open the
    // picker at the earliest allowed date instead of that stale value.
    final DateTime initial = current == null || current.isBefore(earliest)
        ? earliest
        : current;
    final DateTime? picked = await showDatePicker(
      context: context,
      useRootNavigator: true,
      initialDate: initial,
      firstDate: earliest,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _inspectionDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickRepresentative() async {
    final String? picked = await _pickOne(
      title: "Name of Contractor's Representative",
      options: _representatives,
      selectedId: _representativeId,
      emptyMessage: 'No representatives',
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _representativeId = picked;
      _representativeName = _optionLabel(_representatives, picked) ?? picked;
    });
  }

  Future<void> _pickMeasureType(_MeasureRow row) async {
    final String? picked = await _pickOne(
      title: 'Type of Measurement',
      options: <WorkRfiOption>[
        for (final String type in workRfiMeasurementTypes)
          WorkRfiOption(id: type, label: type),
      ],
      selectedId: row.measurementType,
      emptyMessage: 'No types',
    );
    if (picked == null || !mounted) {
      return;
    }
    final List<String> units = workRfiUnitsFor(picked);
    final WorkRfiMeasureFields fields = workRfiFieldsFor(picked);
    setState(() {
      row.measurementType = picked;
      if (!units.contains(row.units)) {
        row.units = units.length == 1 ? units.first : '';
      }
      if (!fields.length) {
        row.length.clear();
      }
      if (!fields.breadth) {
        row.breadth.clear();
      }
      if (!fields.height) {
        row.height.clear();
      }
      if (!fields.weight) {
        row.weight.clear();
      }
      if (!fields.no) {
        row.no.clear();
      }
      if (!fields.totalQty) {
        row.totalQty.clear();
      }
    });
  }

  Future<void> _pickMeasureUnits(_MeasureRow row, List<String> units) async {
    final String? picked = await _pickOne(
      title: 'Units',
      options: <WorkRfiOption>[
        for (final String unit in units) WorkRfiOption(id: unit, label: unit),
      ],
      selectedId: row.units,
      emptyMessage: 'No units',
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => row.units = picked);
  }

  Future<void> _pickSingle({
    required String title,
    required List<WorkRfiOption> options,
    required String selectedId,
    required String emptyMessage,
    required Future<void> Function(String id) onPicked,
  }) async {
    final String? picked = await _pickOne(
      title: title,
      options: options,
      selectedId: selectedId,
      emptyMessage: emptyMessage,
    );
    if (picked == null || !mounted) {
      return;
    }
    await onPicked(picked);
  }

  Future<void> _pickDate({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      useRootNavigator: true,
      initialDate: current ?? _today(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    onPicked(DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      useRootNavigator: true,
      initialTime: _inspectionTime ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() => _inspectionTime = picked);
  }

  Future<String?> _pickOne({
    required String title,
    required List<WorkRfiOption> options,
    required String selectedId,
    required String emptyMessage,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return _OptionPicker(
          title: title,
          options: options,
          selectedId: selectedId,
          emptyMessage: emptyMessage,
        );
      },
    );
  }

  Future<List<String>?> _pickMany({
    required String title,
    required List<WorkRfiOption> options,
    required List<String> selectedIds,
    required String emptyMessage,
  }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return _MultiPicker(
          title: title,
          options: options,
          selectedIds: selectedIds,
          emptyMessage: emptyMessage,
        );
      },
    );
  }

  Future<WorkRfiLayerRange?> _readLayerRange(String structureType) async {
    try {
      if (_offlineCreate) {
        return await OfflineRfiCreate.workLayerRange(ref.read, structureType);
      }
      return await _source.fetchLayerRange(structureType);
    } on Object {
      // Fall back to Layer 1…N + Subgrade Top Layer when the range API fails.
      return null;
    }
  }

  Future<T?> _guard<T>(Future<T> future, String title) async {
    try {
      return await future;
    } on Object catch (error) {
      if (!mounted) {
        return null;
      }
      await _showError(
        error is OfflineCreateLookupMissing
            ? 'Download required data first'
            : title,
        error,
      );
      return null;
    }
  }

  Future<void> _showError(String title, Object error) {
    return AppDialog.show(
      context,
      variant: AppDialogVariant.error,
      title: error is OfflineCreateLookupMissing
          ? 'Download required data first'
          : title,
      message: error is OfflineCreateLookupMissing
          ? OfflineCreateLookupMissing.message
          : error is DioException
          ? userFriendlyErrorMessage(error)
          : error is StateError
          ? error.message
          : error.toString(),
    );
  }

  bool _chainageAlertOpen = false;

  void _onChainageChanged() {
    final String? fromError = workRfiChainageError(
      _chainageFrom.text,
      fieldLabel: 'Chainage From',
    );
    final String? toError = workRfiChainageError(
      _chainageTo.text,
      fieldLabel: 'Chainage To',
    );
    if (fromError == _chainageFromError && toError == _chainageToError) {
      return;
    }
    setState(() {
      _chainageFromError = fromError;
      _chainageToError = toError;
    });
  }

  Future<void> _alertChainage(String fieldLabel, String raw) async {
    final String? message = workRfiChainageError(raw, fieldLabel: fieldLabel);
    if (message == null || _chainageAlertOpen || !mounted) {
      return;
    }
    _chainageAlertOpen = true;
    await AppDialog.show(
      context,
      variant: AppDialogVariant.warning,
      title: fieldLabel,
      message: message,
    );
    _chainageAlertOpen = false;
  }

  void _setRfiRequired(String? value) {
    if (value == null || value == _rfiRequired || _fixedOnEdit) {
      return;
    }
    setState(() => _rfiRequired = value);
    if (value == 'Yes' && _representatives.isEmpty) {
      unawaited(_loadRepresentatives());
    }
    if (value == 'Yes' && _descriptionIds.isNotEmpty) {
      unawaited(_refreshEnclosures());
    }
  }

  void _applyCreateActivity(String structureType) {
    _clearDescriptions();
    if (!workRfiIsEarthworkOrBlanketing(structureType)) {
      _activityCatalog = <WorkRfiActivityOption>[];
      _selectedActivities = <WorkRfiOption>[];
      return;
    }
    final String label =
        _optionLabel(_structureTypes, structureType) ?? structureType;
    final WorkRfiOption option = WorkRfiOption(id: structureType, label: label);
    _activityCatalog = <WorkRfiActivityOption>[
      WorkRfiActivityOption(id: option.id, label: option.label),
    ];
    _selectedActivities = <WorkRfiOption>[option];
    _replaceRows(<WorkRfiMeasurementDraft>[
      WorkRfiMeasurementDraft(
        activityId: option.id,
        activityName: option.label,
        key: option.id,
      ),
    ]);
  }

  Future<void> _loadLayers(String structureType) async {
    final int ticket = ++_layerTicket;
    if (!workRfiShowsLayer(structureType)) {
      if (!mounted || ticket != _layerTicket) {
        return;
      }
      setState(() {
        _layers = <WorkRfiOption>[];
        _layerId = '';
        _loadingLayers = false;
      });
      return;
    }
    if (mounted) {
      setState(() => _loadingLayers = true);
    }
    final WorkRfiLayerRange range =
        await _readLayerRange(structureType) ??
        const WorkRfiLayerRange(
          minLayer: workRfiDefaultMinLayer,
          maxLayer: workRfiDefaultMaxLayer,
        );
    if (!mounted || ticket != _layerTicket) {
      return;
    }
    setState(() {
      _loadingLayers = false;
      _layers = workRfiLayerOptions(
        minLayer: range.minLayer,
        maxLayer: range.maxLayer,
      );
      if (!_layers.any((WorkRfiOption option) => option.id == _layerId)) {
        _layerId = '';
      }
    });
  }

  int _bump({bool resetDescriptions = true}) {
    if (resetDescriptions) {
      _descriptionTicket++;
      _enclosureTicket++;
      _loadingDescriptions = false;
      _loadingEnclosures = false;
    }
    return ++_cascade;
  }

  void _clearContracts() {
    _contractId = '';
    _contracts = <WorkRfiContractOption>[];
    _loadingContracts = false;
    _clearStructureTypes();
  }

  void _clearStructureTypes() {
    _structureType = '';
    _structureTypes = <WorkRfiOption>[];
    _loadingStructureTypes = false;
    _clearStructures();
    _clearChainageFields();
  }

  void _clearStructures() {
    _structureId = '';
    _structures = <WorkRfiOption>[];
    _loadingStructures = false;
    _clearComponents();
  }

  void _clearChainageFields() {
    _layerTicket++;
    _chainageFrom.clear();
    _chainageTo.clear();
    _chainageFromError = null;
    _chainageToError = null;
    _layerId = '';
    _layers = <WorkRfiOption>[];
    _loadingLayers = false;
  }

  void _clearComponents({bool preserveCreateActivity = false}) {
    _selectedComponents = <WorkRfiOption>[];
    _componentOptions = <WorkRfiOption>[];
    _loadingComponents = false;
    _clearElements(preserveCreateActivity: preserveCreateActivity);
  }

  void _clearElements({bool preserveCreateActivity = false}) {
    _selectedElements = <WorkRfiElementOption>[];
    _elementOptions = <WorkRfiElementOption>[];
    _loadingElements = false;
    if (preserveCreateActivity) {
      return;
    }
    _clearActivities();
  }

  void _clearActivities() {
    _activityCatalog = <WorkRfiActivityOption>[];
    _selectedActivities = <WorkRfiOption>[];
    _loadingActivities = false;
    _replaceRows(const <WorkRfiMeasurementDraft>[]);
    _clearDescriptions();
  }

  void _clearDescriptions() {
    _descriptionOptions = <WorkRfiOption>[];
    _descriptionIds = <String>[];
    _loadingDescriptions = false;
    _clearEnclosures();
  }

  void _clearEnclosures() {
    _enclosureOptions = <WorkRfiOption>[];
    _enclosureIds = <String>[];
    _loadingEnclosures = false;
  }

  void _replaceRows(List<WorkRfiMeasurementDraft> drafts) {
    final List<_MeasureRow> previous = _rows;
    _rows = <_MeasureRow>[
      for (final WorkRfiMeasurementDraft draft in drafts) _MeasureRow(draft),
    ];
    _dropRows(previous);
  }

  void _dropRows(List<_MeasureRow> rows) {
    if (rows.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final _MeasureRow row in rows) {
        row.dispose();
      }
    });
  }

  List<WorkRfiOption> _withRepresentative(List<WorkRfiOption> options) {
    if (_representativeId.isEmpty ||
        options.any((WorkRfiOption option) => option.id == _representativeId)) {
      return options;
    }
    return <WorkRfiOption>[
      WorkRfiOption(
        id: _representativeId,
        label: _representativeName.isEmpty
            ? _representativeId
            : _representativeName,
      ),
      ...options,
    ];
  }

  String? _contractLabel(String id) {
    for (final WorkRfiContractOption contract in _contracts) {
      if (contract.id == id) {
        return contract.label;
      }
    }
    return id.isEmpty ? null : id;
  }
}

const List<String> _measureLabels = <String>[
  'S. No.',
  'Component',
  'Element',
  'Activity',
  'Description',
  'Type of Measurement',
  'Units',
  'L',
  'B',
  'H',
  'Weight',
  'No.',
  'Total Qty',
  '',
];

const List<double> _measureWidths = <double>[
  48,
  112,
  112,
  108,
  168,
  132,
  76,
  60,
  60,
  60,
  68,
  60,
  72,
  44,
];

class _MeasureRow {
  _MeasureRow(WorkRfiMeasurementDraft draft)
    : rowKey = draft.rowKey,
      activityId = draft.activityId,
      activityName = draft.activityName,
      component = draft.component,
      element = draft.element,
      measurementType = workRfiMeasurementTypes.contains(draft.measurementType)
          ? draft.measurementType
          : '',
      units = _initialUnits(draft),
      description = TextEditingController(text: draft.description),
      length = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).length,
          raw: draft.length,
        ),
      ),
      breadth = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).breadth,
          raw: draft.breadth,
        ),
      ),
      height = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).height,
          raw: draft.height,
        ),
      ),
      weight = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).weight,
          raw: draft.weight,
        ),
      ),
      no = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).no,
          raw: draft.no,
        ),
      ),
      totalQty = TextEditingController(
        text: _shown(
          draft.measurementType,
          enabled: workRfiFieldsFor(draft.measurementType).totalQty,
          raw: draft.totalQty,
        ),
      );

  final String rowKey;
  final String activityId;
  String activityName;
  final String component;
  final String element;
  String measurementType;
  String units;
  final TextEditingController description;
  final TextEditingController length;
  final TextEditingController breadth;
  final TextEditingController height;
  final TextEditingController weight;
  final TextEditingController no;

  /// Typed Total Qty for Percent rows; other types compute the total.
  final TextEditingController totalQty;
  bool _disposed = false;

  String get groupKey => '$activityId|$component|$element';

  WorkRfiMeasurementDraft toDraft() {
    return WorkRfiMeasurementDraft(
      activityId: activityId,
      activityName: activityName,
      key: rowKey,
      component: component,
      element: element,
      description: description.text,
      measurementType: measurementType,
      units: units,
      length: length.text,
      breadth: breadth.text,
      height: height.text,
      weight: weight.text,
      no: no.text,
      totalQty: totalQty.text,
    );
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    description.dispose();
    length.dispose();
    breadth.dispose();
    height.dispose();
    weight.dispose();
    no.dispose();
    totalQty.dispose();
  }

  static String _initialUnits(WorkRfiMeasurementDraft draft) {
    final List<String> units = workRfiUnitsFor(draft.measurementType);
    if (units.contains(draft.units)) {
      return draft.units;
    }
    if (units.length == 1) {
      return units.first;
    }
    return '';
  }

  static String _shown(
    String type, {
    required bool enabled,
    required String raw,
  }) {
    if (!workRfiMeasurementTypes.contains(type) || !enabled) {
      return '';
    }
    return raw;
  }
}

String? _knownLabel(List<WorkRfiOption> options, String id) {
  for (final WorkRfiOption option in options) {
    if (option.id == id) {
      return option.label;
    }
  }
  return null;
}

String? _optionLabel(List<WorkRfiOption> options, String id) {
  return _knownLabel(options, id) ?? (id.isEmpty ? null : id);
}

List<WorkRfiOption> _optionsFor(List<WorkRfiOption> options, List<String> ids) {
  return <WorkRfiOption>[
    for (final String id in ids)
      WorkRfiOption(id: id, label: _optionLabel(options, id) ?? id),
  ];
}

List<String> _splitCsvIds(String raw) {
  return <String>[
    for (final String part in raw.split(','))
      if (part.trim().isNotEmpty) part.trim(),
  ];
}

List<WorkRfiOption> _optionsForIds(
  List<WorkRfiOption> catalog,
  List<String> ids,
) {
  final List<WorkRfiOption> picked = <WorkRfiOption>[];
  final Set<String> seen = <String>{};
  for (final String id in ids) {
    if (!seen.add(id)) {
      continue;
    }
    WorkRfiOption? match;
    for (final WorkRfiOption option in catalog) {
      if (option.id == id) {
        match = option;
        break;
      }
    }
    picked.add(match ?? WorkRfiOption(id: id, label: id));
  }
  return picked;
}

List<WorkRfiOption> _ensureManyOptions(
  List<WorkRfiOption> options,
  List<String> ids,
) {
  var merged = options;
  for (final String id in ids) {
    merged = _ensureOption(merged, id, id);
  }
  return merged;
}

List<WorkRfiElementOption> _elementsForIds(
  List<WorkRfiElementOption> catalog,
  List<String> ids,
) {
  final List<WorkRfiElementOption> picked = <WorkRfiElementOption>[];
  final Set<String> seen = <String>{};
  for (final String id in ids) {
    if (!seen.add(id)) {
      continue;
    }
    WorkRfiElementOption? match;
    for (final WorkRfiElementOption option in catalog) {
      if (option.id == id) {
        match = option;
        break;
      }
    }
    if (match != null) {
      picked.add(match);
    } else {
      picked.add(WorkRfiElementOption(id: id, label: id, componentName: ''));
    }
  }
  return picked;
}

List<WorkRfiElementOption> _filterSelectedElements(
  List<WorkRfiElementOption> catalog,
  List<WorkRfiElementOption> selected,
) {
  final Map<String, WorkRfiElementOption> byKey =
      <String, WorkRfiElementOption>{
        for (final WorkRfiElementOption option in catalog)
          _elementPickerKey(option): option,
      };
  return <WorkRfiElementOption>[
    for (final WorkRfiElementOption option in selected)
      if (byKey.containsKey(_elementPickerKey(option)))
        byKey[_elementPickerKey(option)]!,
  ];
}

String _elementPickerKey(WorkRfiElementOption option) =>
    '${option.componentName}::${option.id}';

WorkRfiOption _elementPickerOption(WorkRfiElementOption option) =>
    WorkRfiOption(
      id: _elementPickerKey(option),
      label: option.label.isEmpty ? option.id : option.label,
    );

bool _listsEqualById(List<WorkRfiOption> left, List<WorkRfiOption> right) {
  if (left.length != right.length) {
    return false;
  }
  for (var i = 0; i < left.length; i++) {
    if (left[i].id != right[i].id) {
      return false;
    }
  }
  return true;
}

bool _listsEqualByElementKey(
  List<WorkRfiElementOption> left,
  List<WorkRfiElementOption> right,
) {
  if (left.length != right.length) {
    return false;
  }
  for (var i = 0; i < left.length; i++) {
    if (_elementPickerKey(left[i]) != _elementPickerKey(right[i])) {
      return false;
    }
  }
  return true;
}

List<WorkRfiOption> _activityNamesFromEditSelection(
  List<WorkRfiOption> selected,
  List<WorkRfiActivityOption> catalog,
) {
  final Map<String, String> idToName = <String, String>{
    for (final WorkRfiActivityOption option in catalog) option.id: option.label,
  };
  final List<WorkRfiOption> names = <WorkRfiOption>[];
  final Set<String> seen = <String>{};
  for (final WorkRfiOption option in selected) {
    final String name = (idToName[option.id] ?? option.label).trim();
    if (name.isEmpty || !seen.add(name)) {
      continue;
    }
    names.add(WorkRfiOption(id: name, label: name));
  }
  return names;
}

List<WorkRfiMeasurementDraft> _enrichEditRows(
  List<WorkRfiMeasurementDraft> rows,
  List<WorkRfiActivityOption> catalog,
) {
  return <WorkRfiMeasurementDraft>[
    for (final WorkRfiMeasurementDraft row in rows)
      _enrichEditRow(row, catalog),
  ];
}

WorkRfiMeasurementDraft _enrichEditRow(
  WorkRfiMeasurementDraft row,
  List<WorkRfiActivityOption> catalog,
) {
  if (row.component.isNotEmpty && row.element.isNotEmpty) {
    return row;
  }
  WorkRfiActivityOption? match;
  for (final WorkRfiActivityOption option in catalog) {
    if (option.id == row.activityId) {
      match = option;
      break;
    }
  }
  if (match == null) {
    return row;
  }
  return WorkRfiMeasurementDraft(
    activityId: row.activityId,
    activityName: row.activityName,
    key: row.key.isEmpty ? row.activityId : row.key,
    component: row.component.isEmpty ? match.component : row.component,
    element: row.element.isEmpty ? match.element : row.element,
    description: row.description,
    measurementType: row.measurementType,
    units: row.units,
    length: row.length,
    breadth: row.breadth,
    height: row.height,
    weight: row.weight,
    no: row.no,
    totalQty: row.totalQty,
  );
}

List<WorkRfiOption> _ensureOption(
  List<WorkRfiOption> options,
  String id,
  String label,
) {
  if (id.isEmpty || options.any((WorkRfiOption option) => option.id == id)) {
    return options;
  }
  return <WorkRfiOption>[
    WorkRfiOption(id: id, label: label.isEmpty ? id : label),
    ...options,
  ];
}

List<WorkRfiContractOption> _ensureContract(
  List<WorkRfiContractOption> options,
  String id,
  String projectId,
) {
  if (id.isEmpty ||
      options.any((WorkRfiContractOption option) => option.id == id)) {
    return options;
  }
  return <WorkRfiContractOption>[
    WorkRfiContractOption(id: id, label: id, projectId: projectId),
    ...options,
  ];
}

List<WorkRfiOption> _dedupe(List<WorkRfiOption> options) {
  final Set<String> seen = <String>{};
  return <WorkRfiOption>[
    for (final WorkRfiOption option in options)
      if (option.id.isNotEmpty && seen.add(option.id)) option,
  ];
}

DateTime _today() {
  final DateTime now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

TimeOfDay? _timeOf(String raw) {
  final String api = workRfiApiTime(raw);
  if (api.isEmpty) {
    return null;
  }
  final List<String> parts = api.split(':');
  return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
}

String _apiTime(TimeOfDay time) {
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _OptionPicker extends StatefulWidget {
  const _OptionPicker({
    required this.title,
    required this.options,
    required this.selectedId,
    required this.emptyMessage,
  });

  final String title;
  final List<WorkRfiOption> options;
  final String selectedId;
  final String emptyMessage;

  @override
  State<_OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends State<_OptionPicker> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = _search.text.trim().toLowerCase();
    final List<WorkRfiOption> visible = <WorkRfiOption>[
      for (final WorkRfiOption option in widget.options)
        if (query.isEmpty || option.label.toLowerCase().contains(query)) option,
    ];
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.55;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              widget.title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (widget.options.length > 8)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _WorkRfiTextField(
                controller: _search,
                hint: 'Search',
                dense: true,
                prefixIcon: Icons.search_rounded,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      widget.options.isEmpty
                          ? widget.emptyMessage
                          : 'No matches',
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: <Widget>[
                      for (final WorkRfiOption option in visible)
                        ListTile(
                          selected: option.id == widget.selectedId,
                          selectedTileColor: _menuSelectedFill(context),
                          selectedColor: _menuSelectedInk(context),
                          title: Text(
                            option.label,
                            style: TextStyle(
                              fontWeight: option.id == widget.selectedId
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: option.id == widget.selectedId
                                  ? _menuSelectedInk(context)
                                  : _valueColor(context),
                            ),
                          ),
                          trailing: option.id == widget.selectedId
                              ? Icon(
                                  Icons.check_rounded,
                                  color: _menuSelectedInk(context),
                                )
                              : null,
                          onTap: () => Navigator.pop(context, option.id),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _MultiPicker extends StatefulWidget {
  const _MultiPicker({
    required this.title,
    required this.options,
    required this.selectedIds,
    required this.emptyMessage,
  });

  final String title;
  final List<WorkRfiOption> options;
  final List<String> selectedIds;
  final String emptyMessage;

  @override
  State<_MultiPicker> createState() => _MultiPickerState();
}

class _MultiPickerState extends State<_MultiPicker> {
  final TextEditingController _search = TextEditingController();
  late final List<String> _selected = List<String>.from(widget.selectedIds);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = _search.text.trim().toLowerCase();
    final List<WorkRfiOption> visible = <WorkRfiOption>[
      for (final WorkRfiOption option in widget.options)
        if (query.isEmpty || option.label.toLowerCase().contains(query)) option,
    ];
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.55;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              widget.title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (widget.options.length > 8)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _WorkRfiTextField(
                controller: _search,
                hint: 'Search',
                dense: true,
                prefixIcon: Icons.search_rounded,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: visible.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      widget.options.isEmpty
                          ? widget.emptyMessage
                          : 'No matches',
                    ),
                  )
                : Theme(
                    data: _menuCheckboxTheme(context),
                    child: ListView(
                      shrinkWrap: true,
                      children: <Widget>[
                        for (final WorkRfiOption option in visible)
                          CheckboxListTile(
                            value: _selected.contains(option.id),
                            selected: _selected.contains(option.id),
                            selectedTileColor: _menuSelectedFill(context),
                            activeColor: _menuSelectedInk(context),
                            checkColor:
                                Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF071422)
                                : Colors.white,
                            title: Text(
                              option.label,
                              style: TextStyle(
                                fontWeight: _selected.contains(option.id)
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: _selected.contains(option.id)
                                    ? _menuSelectedInk(context)
                                    : _valueColor(context),
                              ),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (bool? checked) {
                              setState(() {
                                if (checked ?? false) {
                                  if (!_selected.contains(option.id)) {
                                    _selected.add(option.id);
                                  }
                                } else {
                                  _selected.remove(option.id);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 40),
                  ),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, 40),
                    backgroundColor: AppTheme.brandPrimary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldTone {
  const _FieldTone({
    required this.fill,
    required this.border,
    required this.width,
    required this.foreground,
  });

  final Color fill;
  final Color border;
  final double width;
  final Color foreground;
}

_FieldTone _fieldTone(
  BuildContext context, {
  required bool enabled,
  required bool focused,
  required bool selected,
}) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  if (!enabled) {
    // Dark: elevated muted surface (not near-black) so disabled cells stay
    // readable against the navy card. Light keeps the existing grey wash.
    if (dark) {
      final ColorScheme scheme = Theme.of(context).colorScheme;
      final Color base = AppPalette.of(context).cardSurface;
      return _FieldTone(
        fill: Color.alphaBlend(scheme.onSurface.withValues(alpha: 0.12), base),
        border: scheme.onSurface.withValues(alpha: 0.32),
        width: 1,
        foreground: scheme.onSurface.withValues(alpha: 0.68),
      );
    }
    return const _FieldTone(
      fill: Color(0xFFE7EDF4),
      border: Color(0xFFC9D4E3),
      width: 1,
      foreground: Color(0xFF475569),
    );
  }
  if (focused) {
    return dark
        ? const _FieldTone(
            fill: Color(0xFF0E2A4A),
            border: Color(0xFF9DC0F0),
            width: 2,
            foreground: Color(0xFFF2F6FC),
          )
        : const _FieldTone(
            fill: Color(0xFFE7F0FA),
            border: Color(0xFF0B2F63),
            width: 2,
            foreground: Color(0xFF0F172A),
          );
  }
  if (selected) {
    return dark
        ? const _FieldTone(
            fill: Color(0xFF123055),
            border: Color(0xFF9DC0F0),
            width: 1.5,
            foreground: Color(0xFFF2F6FC),
          )
        : const _FieldTone(
            fill: Color(0xFFFFFFFF),
            border: Color(0xFF1E4F8A),
            width: 1.5,
            foreground: Color(0xFF0F172A),
          );
  }
  return dark
      ? const _FieldTone(
          fill: Color(0xFF10243C),
          border: Color(0xFF7A9CC4),
          width: 1,
          foreground: Color(0xFFB7C7DC),
        )
      : const _FieldTone(
          fill: Color(0xFFFFFFFF),
          border: Color(0xFFC5D2E2),
          width: 1,
          foreground: Color(0xFF64748B),
        );
}

Color _valueColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFF2F6FC)
      : const Color(0xFF0F172A);
}

Color _hintColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFB7C7DC)
      : const Color(0xFF64748B);
}

Color _fieldText(
  BuildContext context, {
  required bool enabled,
  required bool hasValue,
}) {
  if (!enabled) {
    return _fieldTone(
      context,
      enabled: false,
      focused: false,
      selected: false,
    ).foreground;
  }
  return hasValue ? _valueColor(context) : _hintColor(context);
}

Color _menuSelectedInk(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF9DC0F0)
      : AppTheme.brandPrimary;
}

Color _menuSelectedFill(BuildContext context) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  return _menuSelectedInk(context).withValues(alpha: dark ? 0.22 : 0.1);
}

ThemeData _menuCheckboxTheme(BuildContext context) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  final Color mark = _menuSelectedInk(context);
  return Theme.of(context).copyWith(
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: mark, width: 1.5),
      checkColor: WidgetStatePropertyAll<Color>(
        dark ? const Color(0xFF071422) : Colors.white,
      ),
      fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.selected)) {
          return mark;
        }
        return Colors.transparent;
      }),
    ),
  );
}

class _WorkRfiBox extends StatefulWidget {
  const _WorkRfiBox({
    super.key,
    required this.enabled,
    required this.selected,
    required this.onTap,
    required this.child,
    this.onClear,
    this.trailing,
    this.radius = AppTheme.cardRadius,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  final bool enabled;
  final bool selected;
  final Future<void> Function()? onTap;
  final Widget child;
  final VoidCallback? onClear;
  final Widget? trailing;
  final double radius;
  final double minHeight;
  final EdgeInsets padding;

  @override
  State<_WorkRfiBox> createState() => _WorkRfiBoxState();
}

class _WorkRfiBoxState extends State<_WorkRfiBox> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_rebuild);
  }

  @override
  void dispose() {
    _focus.removeListener(_rebuild);
    _focus.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool focused = widget.enabled && _focus.hasFocus;
    final _FieldTone tone = _fieldTone(
      context,
      enabled: widget.enabled,
      focused: focused,
      selected: widget.selected,
    );
    final Color iconColor = !widget.enabled
        ? tone.foreground
        : focused
        ? tone.border
        : widget.selected
        ? _valueColor(context)
        : _hintColor(context);
    return Focus(
      focusNode: _focus,
      child: Material(
        color: tone.fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.radius),
          side: BorderSide(color: tone.border, width: tone.width),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          onTap: widget.enabled && widget.onTap != null
              ? () async {
                  _focus.requestFocus();
                  await widget.onTap!();
                  if (mounted) {
                    _focus.requestFocus();
                  }
                }
              : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: widget.minHeight),
            child: Padding(
              padding: widget.padding,
              child: IconTheme(
                data: IconThemeData(color: iconColor, size: 18),
                child: Row(
                  children: <Widget>[
                    Expanded(child: widget.child),
                    if (widget.onClear != null)
                      IconButton(
                        tooltip: 'Clear',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.enabled ? widget.onClear : null,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: iconColor,
                        ),
                      ),
                    widget.trailing ??
                        Icon(Icons.arrow_drop_down_rounded, color: iconColor),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkRfiTextField extends StatefulWidget {
  const _WorkRfiTextField({
    required this.controller,
    this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.enabled = true,
    this.dense = false,
    this.radius = 12,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onUnfocus,
    this.prefixIcon,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String? hint;
  final int minLines;
  final int maxLines;
  final bool enabled;
  final bool dense;
  final double radius;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onUnfocus;
  final IconData? prefixIcon;
  final TextInputAction? textInputAction;

  @override
  State<_WorkRfiTextField> createState() => _WorkRfiTextFieldState();
}

class _WorkRfiTextFieldState extends State<_WorkRfiTextField> {
  final FocusNode _focus = FocusNode();

  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    widget.controller.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(_WorkRfiTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    widget.controller.removeListener(_rebuild);
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() {
    final bool hasFocus = _focus.hasFocus;
    final bool lostFocus = _focused && !hasFocus;
    _focused = hasFocus;
    _rebuild();
    if (lostFocus) {
      widget.onUnfocus?.call();
    }
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool focused = widget.enabled && _focus.hasFocus;
    final bool selected = widget.controller.text.trim().isNotEmpty;
    final _FieldTone tone = _fieldTone(
      context,
      enabled: widget.enabled,
      focused: focused,
      selected: selected,
    );
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      borderSide: BorderSide(color: tone.border, width: tone.width),
    );
    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      enabled: widget.enabled,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textInputAction: widget.textInputAction,
      style: TextStyle(
        fontSize: widget.dense ? 13 : null,
        color: _valueColor(context),
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(
          color: _hintColor(context),
          fontWeight: FontWeight.w500,
          fontSize: widget.dense ? 13 : null,
        ),
        filled: true,
        fillColor: tone.fill,
        isDense: widget.dense,
        contentPadding: widget.dense
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 10)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        prefixIcon: widget.prefixIcon == null
            ? null
            : Icon(
                widget.prefixIcon,
                color: focused ? tone.border : _hintColor(context),
              ),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
        disabledBorder: border,
      ),
      onChanged: widget.onChanged,
    );
  }
}

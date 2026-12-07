import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_assign_executive_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_assign_executive.dart';

final rfiAssignFormControllerProvider =
    NotifierProvider.autoDispose<RfiAssignFormController, RfiAssignFormState>(
      RfiAssignFormController.new,
    );

final rfiAssignLogControllerProvider =
    NotifierProvider.autoDispose<RfiAssignLogController, RfiAssignLogState>(
      RfiAssignLogController.new,
    );

class RfiAssignFormState {
  const RfiAssignFormState({
    this.projects = const <RfiAssignProject>[],
    this.contracts = const <RfiAssignContract>[],
    this.structureTypes = const <String>[],
    this.structures = const <RfiAssignStructureOption>[],
    this.executives = const <RfiAssignExecutiveOption>[],
    this.projectId,
    this.contractIds = const <String>{},
    this.selectedStructureTypes = const <String>{},
    this.selectedStructureIds = const <int>{},
    this.selectedExecutiveIds = const <String>{},
    this.loadingProjects = true,
    this.loadingContracts = false,
    this.loadingStructureTypes = false,
    this.loadingStructures = false,
    this.loadingExecutives = false,
    this.submitting = false,
    this.projectError,
    this.contractError,
    this.structureTypeError,
    this.structureError,
    this.executiveError,
  });

  final List<RfiAssignProject> projects;
  final List<RfiAssignContract> contracts;
  final List<String> structureTypes;
  final List<RfiAssignStructureOption> structures;
  final List<RfiAssignExecutiveOption> executives;
  final String? projectId;
  final Set<String> contractIds;
  final Set<String> selectedStructureTypes;
  final Set<int> selectedStructureIds;
  final Set<String> selectedExecutiveIds;
  final bool loadingProjects;
  final bool loadingContracts;
  final bool loadingStructureTypes;
  final bool loadingStructures;
  final bool loadingExecutives;
  final bool submitting;
  final Object? projectError;
  final Object? contractError;
  final Object? structureTypeError;
  final Object? structureError;
  final Object? executiveError;

  bool get hasProject => projectId != null && projectId!.isNotEmpty;
  bool get hasContracts => contractIds.isNotEmpty;
  bool get hasStructureTypes => selectedStructureTypes.isNotEmpty;

  bool get anyLoading =>
      loadingProjects ||
      loadingContracts ||
      loadingStructureTypes ||
      loadingStructures ||
      loadingExecutives ||
      submitting;

  RfiAssignFormState copyWith({
    List<RfiAssignProject>? projects,
    List<RfiAssignContract>? contracts,
    List<String>? structureTypes,
    List<RfiAssignStructureOption>? structures,
    List<RfiAssignExecutiveOption>? executives,
    Object? projectId = _keep,
    Set<String>? contractIds,
    Set<String>? selectedStructureTypes,
    Set<int>? selectedStructureIds,
    Set<String>? selectedExecutiveIds,
    bool? loadingProjects,
    bool? loadingContracts,
    bool? loadingStructureTypes,
    bool? loadingStructures,
    bool? loadingExecutives,
    bool? submitting,
    Object? projectError = _keep,
    Object? contractError = _keep,
    Object? structureTypeError = _keep,
    Object? structureError = _keep,
    Object? executiveError = _keep,
    bool clearProjectError = false,
    bool clearContractError = false,
    bool clearStructureTypeError = false,
    bool clearStructureError = false,
    bool clearExecutiveError = false,
  }) {
    return RfiAssignFormState(
      projects: projects ?? this.projects,
      contracts: contracts ?? this.contracts,
      structureTypes: structureTypes ?? this.structureTypes,
      structures: structures ?? this.structures,
      executives: executives ?? this.executives,
      projectId: identical(projectId, _keep)
          ? this.projectId
          : projectId as String?,
      contractIds: contractIds ?? this.contractIds,
      selectedStructureTypes:
          selectedStructureTypes ?? this.selectedStructureTypes,
      selectedStructureIds: selectedStructureIds ?? this.selectedStructureIds,
      selectedExecutiveIds: selectedExecutiveIds ?? this.selectedExecutiveIds,
      loadingProjects: loadingProjects ?? this.loadingProjects,
      loadingContracts: loadingContracts ?? this.loadingContracts,
      loadingStructureTypes:
          loadingStructureTypes ?? this.loadingStructureTypes,
      loadingStructures: loadingStructures ?? this.loadingStructures,
      loadingExecutives: loadingExecutives ?? this.loadingExecutives,
      submitting: submitting ?? this.submitting,
      projectError: clearProjectError
          ? null
          : (identical(projectError, _keep) ? this.projectError : projectError),
      contractError: clearContractError
          ? null
          : (identical(contractError, _keep)
                ? this.contractError
                : contractError),
      structureTypeError: clearStructureTypeError
          ? null
          : (identical(structureTypeError, _keep)
                ? this.structureTypeError
                : structureTypeError),
      structureError: clearStructureError
          ? null
          : (identical(structureError, _keep)
                ? this.structureError
                : structureError),
      executiveError: clearExecutiveError
          ? null
          : (identical(executiveError, _keep)
                ? this.executiveError
                : executiveError),
    );
  }
}

class RfiAssignLogState {
  const RfiAssignLogState({
    this.rows = const <RfiAssignExecutiveLog>[],
    this.loading = true,
    this.error,
  });

  final List<RfiAssignExecutiveLog> rows;
  final bool loading;
  final Object? error;

  RfiAssignLogState copyWith({
    List<RfiAssignExecutiveLog>? rows,
    bool? loading,
    Object? error = _keep,
    bool clearError = false,
  }) {
    return RfiAssignLogState(
      rows: rows ?? this.rows,
      loading: loading ?? this.loading,
      error: clearError ? null : (identical(error, _keep) ? this.error : error),
    );
  }
}

const Object _keep = Object();

class RfiAssignFormController extends AutoDisposeNotifier<RfiAssignFormState> {
  int _life = 0;
  bool _disposed = false;
  int _contractTicket = 0;
  int _dependentTicket = 0;
  int _structureTicket = 0;

  @override
  RfiAssignFormState build() {
    final int life = ++_life;
    _disposed = false;
    ref.onDispose(() {
      if (_life == life) {
        _disposed = true;
      }
    });
    Future<void>.microtask(() {
      if (_disposed || _life != life) {
        return;
      }
      loadProjects();
    });
    return const RfiAssignFormState();
  }

  Future<void> refresh() async {
    await loadProjects();
    if (_disposed || state.projectError != null) {
      return;
    }
    final String? projectId = state.projectId;
    if (projectId == null) {
      return;
    }
    final bool stillListed = state.projects.any(
      (RfiAssignProject project) => project.projectId == projectId,
    );
    if (!stillListed) {
      reset(keepProjects: true);
      return;
    }
    await reloadContracts(keepSelection: true);
    if (state.contractIds.isNotEmpty) {
      await reloadDependents(keepStructureTypes: true, keepExecutives: true);
      if (state.selectedStructureTypes.isNotEmpty) {
        await reloadStructures(keepSelection: true);
      }
    }
  }

  Future<void> loadProjects() async {
    state = state.copyWith(loadingProjects: true, clearProjectError: true);
    try {
      final List<RfiAssignProject> projects = await ref
          .read(rfiAssignExecutiveRemoteDataSourceProvider)
          .fetchProjects();
      if (_disposed) {
        return;
      }
      state = state.copyWith(projects: projects, loadingProjects: false);
    } on Object catch (error) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(loadingProjects: false, projectError: error);
    }
  }

  Future<void> selectProject(String? projectId) async {
    if (projectId == state.projectId) {
      return;
    }
    final int ticket = ++_contractTicket;
    ++_dependentTicket;
    ++_structureTicket;
    state = state.copyWith(
      projectId: projectId,
      contracts: const <RfiAssignContract>[],
      contractIds: const <String>{},
      structureTypes: const <String>[],
      structures: const <RfiAssignStructureOption>[],
      executives: const <RfiAssignExecutiveOption>[],
      selectedStructureTypes: const <String>{},
      selectedStructureIds: const <int>{},
      selectedExecutiveIds: const <String>{},
      loadingContracts: projectId != null && projectId.isNotEmpty,
      loadingStructureTypes: false,
      loadingStructures: false,
      loadingExecutives: false,
      clearContractError: true,
      clearStructureTypeError: true,
      clearStructureError: true,
      clearExecutiveError: true,
    );
    if (projectId == null || projectId.isEmpty) {
      return;
    }
    await _loadContracts(<String>[projectId], ticket, keepSelection: false);
  }

  Future<void> reloadContracts({required bool keepSelection}) async {
    final String? projectId = state.projectId;
    if (projectId == null || projectId.isEmpty) {
      return;
    }
    final int ticket = ++_contractTicket;
    state = state.copyWith(loadingContracts: true, clearContractError: true);
    await _loadContracts(
      <String>[projectId],
      ticket,
      keepSelection: keepSelection,
    );
  }

  Future<void> setContracts(Set<String> contractIds) async {
    if (Set<String>.from(contractIds) == state.contractIds) {
      return;
    }
    final int ticket = ++_dependentTicket;
    ++_structureTicket;
    state = state.copyWith(
      contractIds: contractIds,
      structureTypes: const <String>[],
      structures: const <RfiAssignStructureOption>[],
      executives: const <RfiAssignExecutiveOption>[],
      selectedStructureTypes: const <String>{},
      selectedStructureIds: const <int>{},
      selectedExecutiveIds: const <String>{},
      loadingStructureTypes: contractIds.isNotEmpty,
      loadingStructures: false,
      loadingExecutives: contractIds.isNotEmpty,
      clearStructureTypeError: true,
      clearStructureError: true,
      clearExecutiveError: true,
    );
    if (contractIds.isEmpty) {
      return;
    }
    await _loadDependents(contractIds.toList(growable: false), ticket);
  }

  void toggleSelectAllContracts() {
    if (state.contracts.isEmpty) {
      return;
    }
    final Set<String> all = state.contracts
        .map((RfiAssignContract item) => item.contractIdFk)
        .toSet();
    if (state.contractIds.length == all.length) {
      setContracts(const <String>{});
    } else {
      setContracts(all);
    }
  }

  Future<void> reloadDependents({
    required bool keepStructureTypes,
    required bool keepExecutives,
  }) async {
    if (state.contractIds.isEmpty) {
      return;
    }
    final int ticket = ++_dependentTicket;
    state = state.copyWith(
      loadingStructureTypes: true,
      loadingExecutives: true,
      clearStructureTypeError: true,
      clearExecutiveError: true,
    );
    await _loadDependents(
      state.contractIds.toList(growable: false),
      ticket,
      keepStructureTypes: keepStructureTypes,
      keepExecutives: keepExecutives,
    );
  }

  Future<void> setStructureTypes(Set<String> types) async {
    if (Set<String>.from(types) == state.selectedStructureTypes) {
      return;
    }
    final int ticket = ++_structureTicket;
    state = state.copyWith(
      selectedStructureTypes: types,
      structures: const <RfiAssignStructureOption>[],
      selectedStructureIds: const <int>{},
      loadingStructures: types.isNotEmpty && state.contractIds.isNotEmpty,
      clearStructureError: true,
    );
    if (types.isEmpty || state.contractIds.isEmpty) {
      return;
    }
    await _loadStructures(
      contractIds: state.contractIds.toList(growable: false),
      structureTypes: types.toList(growable: false),
      ticket: ticket,
      keepSelection: false,
    );
  }

  void toggleSelectAllStructureTypes() {
    if (state.structureTypes.isEmpty) {
      return;
    }
    final Set<String> all = state.structureTypes.toSet();
    if (state.selectedStructureTypes.length == all.length) {
      setStructureTypes(const <String>{});
    } else {
      setStructureTypes(all);
    }
  }

  Future<void> reloadStructures({required bool keepSelection}) async {
    if (state.contractIds.isEmpty || state.selectedStructureTypes.isEmpty) {
      return;
    }
    final int ticket = ++_structureTicket;
    state = state.copyWith(loadingStructures: true, clearStructureError: true);
    await _loadStructures(
      contractIds: state.contractIds.toList(growable: false),
      structureTypes: state.selectedStructureTypes.toList(growable: false),
      ticket: ticket,
      keepSelection: keepSelection,
    );
  }

  void setStructureIds(Set<int> ids) {
    state = state.copyWith(selectedStructureIds: ids);
  }

  void toggleSelectAllStructures() {
    if (state.structures.isEmpty) {
      return;
    }
    final Set<int> all = state.structures
        .map((RfiAssignStructureOption s) => s.structureId)
        .toSet();
    if (state.selectedStructureIds.length == all.length) {
      setStructureIds(const <int>{});
    } else {
      setStructureIds(all);
    }
  }

  void setExecutiveIds(Set<String> ids) {
    state = state.copyWith(selectedExecutiveIds: ids);
  }

  void toggleSelectAllExecutives() {
    if (state.executives.isEmpty) {
      return;
    }
    final Set<String> all = state.executives
        .map((RfiAssignExecutiveOption e) => e.userId)
        .toSet();
    if (state.selectedExecutiveIds.length == all.length) {
      setExecutiveIds(const <String>{});
    } else {
      setExecutiveIds(all);
    }
  }

  void reset({bool keepProjects = false}) {
    ++_contractTicket;
    ++_dependentTicket;
    ++_structureTicket;
    state = RfiAssignFormState(
      projects: keepProjects ? state.projects : const <RfiAssignProject>[],
      loadingProjects: keepProjects ? false : state.loadingProjects,
      projectError: keepProjects ? state.projectError : null,
    );
    if (!keepProjects) {
      Future<void>.microtask(loadProjects);
    }
  }

  String? validateSubmit() {
    if (!state.hasProject) {
      return 'Select a project.';
    }
    if (state.contractIds.isEmpty) {
      return 'Select at least one contract.';
    }
    if (state.selectedStructureTypes.isEmpty) {
      return 'Select at least one structure type.';
    }
    if (state.selectedStructureIds.isEmpty) {
      return 'Select at least one structure.';
    }
    if (state.selectedExecutiveIds.isEmpty) {
      return 'Select at least one executive.';
    }
    return null;
  }

  Future<String> submit() async {
    final String? validation = validateSubmit();
    if (validation != null) {
      throw StateError(validation);
    }
    final List<RfiAssignContract> contracts = state.contracts
        .where(
          (RfiAssignContract c) => state.contractIds.contains(c.contractIdFk),
        )
        .toList(growable: false);
    final List<RfiAssignStructureOption> structures = state.structures
        .where(
          (RfiAssignStructureOption s) =>
              state.selectedStructureIds.contains(s.structureId),
        )
        .toList(growable: false);
    final List<RfiAssignExecutiveOption> executives = state.executives
        .where(
          (RfiAssignExecutiveOption e) =>
              state.selectedExecutiveIds.contains(e.userId),
        )
        .toList(growable: false);
    final Map<String, dynamic> body = buildRfiAssignExecutiveSubmitBody(
      contracts: contracts,
      structures: structures,
      executives: executives,
    );
    state = state.copyWith(submitting: true);
    try {
      final String message = await ref
          .read(rfiAssignExecutiveRemoteDataSourceProvider)
          .submitAssignExecutive(body);
      if (_disposed) {
        return message;
      }
      state = state.copyWith(submitting: false);
      return message;
    } on Object {
      if (_disposed) {
        rethrow;
      }
      state = state.copyWith(submitting: false);
      rethrow;
    }
  }

  Future<void> _loadContracts(
    List<String> projectIds,
    int ticket, {
    required bool keepSelection,
  }) async {
    final Set<String> previous = keepSelection
        ? Set<String>.from(state.contractIds)
        : const <String>{};
    try {
      final List<RfiAssignContract> contracts = await ref
          .read(rfiAssignExecutiveRemoteDataSourceProvider)
          .fetchContracts(projectIds);
      if (_disposed || ticket != _contractTicket) {
        return;
      }
      final Set<String> kept = previous
          .where(
            (String id) => contracts.any(
              (RfiAssignContract contract) => contract.contractIdFk == id,
            ),
          )
          .toSet();
      state = state.copyWith(
        contracts: contracts,
        contractIds: kept,
        loadingContracts: false,
        clearContractError: true,
      );
      if (kept.isNotEmpty) {
        await setContracts(kept);
      }
    } on Object catch (error) {
      if (_disposed || ticket != _contractTicket) {
        return;
      }
      state = state.copyWith(
        contracts: const <RfiAssignContract>[],
        contractIds: const <String>{},
        loadingContracts: false,
        contractError: error,
      );
    }
  }

  Future<void> _loadDependents(
    List<String> contractIds,
    int ticket, {
    bool keepStructureTypes = false,
    bool keepExecutives = false,
  }) async {
    final Set<String> previousTypes = keepStructureTypes
        ? Set<String>.from(state.selectedStructureTypes)
        : const <String>{};
    final Set<String> previousExecs = keepExecutives
        ? Set<String>.from(state.selectedExecutiveIds)
        : const <String>{};
    try {
      final RfiAssignExecutiveRemoteDataSource source = ref.read(
        rfiAssignExecutiveRemoteDataSourceProvider,
      );
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchStructureTypes(contractIds),
        source.fetchExecutives(contractIds),
      ]);
      if (_disposed || ticket != _dependentTicket) {
        return;
      }
      final List<String> types = results[0] as List<String>;
      final List<RfiAssignExecutiveOption> executives =
          results[1] as List<RfiAssignExecutiveOption>;
      final Set<String> keptTypes = previousTypes
          .where((String type) => types.contains(type))
          .toSet();
      final Set<String> keptExecs = previousExecs
          .where(
            (String id) => executives.any(
              (RfiAssignExecutiveOption row) => row.userId == id,
            ),
          )
          .toSet();
      state = state.copyWith(
        structureTypes: types,
        executives: executives,
        selectedStructureTypes: keptTypes,
        selectedExecutiveIds: keptExecs,
        loadingStructureTypes: false,
        loadingExecutives: false,
        clearStructureTypeError: true,
        clearExecutiveError: true,
      );
      if (keptTypes.isNotEmpty) {
        await setStructureTypes(keptTypes);
      } else {
        state = state.copyWith(
          structures: const <RfiAssignStructureOption>[],
          selectedStructureIds: const <int>{},
        );
      }
    } on Object catch (error) {
      if (_disposed || ticket != _dependentTicket) {
        return;
      }
      state = state.copyWith(
        structureTypes: const <String>[],
        executives: const <RfiAssignExecutiveOption>[],
        selectedStructureTypes: const <String>{},
        selectedExecutiveIds: const <String>{},
        loadingStructureTypes: false,
        loadingExecutives: false,
        structureTypeError: error,
        executiveError: error,
      );
    }
  }

  Future<void> _loadStructures({
    required List<String> contractIds,
    required List<String> structureTypes,
    required int ticket,
    required bool keepSelection,
  }) async {
    final Set<int> previous = keepSelection
        ? Set<int>.from(state.selectedStructureIds)
        : const <int>{};
    try {
      final List<RfiAssignStructureOption> structures = await ref
          .read(rfiAssignExecutiveRemoteDataSourceProvider)
          .fetchStructures(
            contractIds: contractIds,
            structureTypes: structureTypes,
          );
      if (_disposed || ticket != _structureTicket) {
        return;
      }
      final Set<int> kept = previous
          .where(
            (int id) => structures.any(
              (RfiAssignStructureOption row) => row.structureId == id,
            ),
          )
          .toSet();
      state = state.copyWith(
        structures: structures,
        selectedStructureIds: kept,
        loadingStructures: false,
        clearStructureError: true,
      );
    } on Object catch (error) {
      if (_disposed || ticket != _structureTicket) {
        return;
      }
      state = state.copyWith(
        structures: const <RfiAssignStructureOption>[],
        selectedStructureIds: const <int>{},
        loadingStructures: false,
        structureError: error,
      );
    }
  }
}

class RfiAssignLogController extends AutoDisposeNotifier<RfiAssignLogState> {
  int _life = 0;
  bool _disposed = false;
  int _ticket = 0;

  @override
  RfiAssignLogState build() {
    final int life = ++_life;
    _disposed = false;
    ref.onDispose(() {
      if (_life == life) {
        _disposed = true;
      }
    });
    Future<void>.microtask(() {
      if (_disposed || _life != life) {
        return;
      }
      load();
    });
    return const RfiAssignLogState();
  }

  Future<void> load() async {
    final int ticket = ++_ticket;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final List<RfiAssignExecutiveLog> rows = await ref
          .read(rfiAssignExecutiveRemoteDataSourceProvider)
          .fetchLogs();
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(rows: rows, loading: false, clearError: true);
    } on Object catch (error) {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> deleteAssignment(int id) {
    return ref
        .read(rfiAssignExecutiveRemoteDataSourceProvider)
        .deleteAssignment(id);
  }
}

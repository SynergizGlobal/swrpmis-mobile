import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';

final activityRegisterControllerProvider =
    NotifierProvider.autoDispose<
      ActivityRegisterController,
      ActivityRegisterState
    >(ActivityRegisterController.new);

class ActivityRegisterState {
  const ActivityRegisterState({
    required this.query,
    required this.snapshot,
    required this.loading,
    required this.loadingFilters,
    required this.error,
    required this.bootstrapped,
  });

  factory ActivityRegisterState.initial() {
    return const ActivityRegisterState(
      query: ActivityRegisterListQuery(),
      snapshot: ActivityRegisterSnapshot.empty,
      loading: true,
      loadingFilters: false,
      error: null,
      bootstrapped: false,
    );
  }

  final ActivityRegisterListQuery query;
  final ActivityRegisterSnapshot snapshot;
  final bool loading;
  final bool loadingFilters;
  final Object? error;
  final bool bootstrapped;

  ActivityRegisterState copyWith({
    ActivityRegisterListQuery? query,
    ActivityRegisterSnapshot? snapshot,
    bool? loading,
    bool? loadingFilters,
    Object? error = _keepError,
    bool clearError = false,
    bool? bootstrapped,
  }) {
    return ActivityRegisterState(
      query: query ?? this.query,
      snapshot: snapshot ?? this.snapshot,
      loading: loading ?? this.loading,
      loadingFilters: loadingFilters ?? this.loadingFilters,
      error: clearError
          ? null
          : identical(error, _keepError)
          ? this.error
          : error,
      bootstrapped: bootstrapped ?? this.bootstrapped,
    );
  }
}

const Object _keepError = Object();

class ActivityRegisterController
    extends AutoDisposeNotifier<ActivityRegisterState> {
  int _ticket = 0;
  int _life = 0;
  bool _disposed = false;

  @override
  ActivityRegisterState build() {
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
      bootstrap();
    });
    return ActivityRegisterState.initial();
  }

  ActivityRegisterRemoteDataSource get _source =>
      ref.read(activityRegisterRemoteDataSourceProvider);

  Future<void> bootstrap() async {
    final int ticket = ++_ticket;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final ActivityRegisterPermissions permissions = await _source
          .fetchPermissions();
      if (_disposed || ticket != _ticket) {
        return;
      }
      if (!permissions.canView) {
        state = state.copyWith(
          snapshot: state.snapshot.copyWith(permissions: permissions),
          loading: false,
          bootstrapped: true,
          clearError: true,
        );
        return;
      }
      final List<ActivityRegisterContract> contracts = await _source
          .fetchContracts();
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(
          permissions: permissions,
          contracts: contracts,
          structureTypes: const <ActivityRegisterOption>[],
          structures: const <ActivityRegisterOption>[],
          activities: const <ActivityRow>[],
          loaded: false,
        ),
        loading: false,
        bootstrapped: true,
        clearError: true,
      );
    } on Object catch (error) {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(loading: false, bootstrapped: true, error: error);
    }
  }

  Future<void> selectProject(String projectId) async {
    final String id = projectId.trim();
    state = state.copyWith(
      query: state.query.copyWith(
        projectId: id,
        contractId: '',
        structureType: '',
        structure: '',
      ),
      snapshot: state.snapshot.copyWith(
        structureTypes: const <ActivityRegisterOption>[],
        structures: const <ActivityRegisterOption>[],
        activities: const <ActivityRow>[],
        loaded: false,
      ),
      clearError: true,
    );
  }

  Future<void> selectContract(String contractId) async {
    final String id = contractId.trim();
    state = state.copyWith(
      query: state.query.copyWith(
        contractId: id,
        structureType: '',
        structure: '',
      ),
      snapshot: state.snapshot.copyWith(
        structureTypes: const <ActivityRegisterOption>[],
        structures: const <ActivityRegisterOption>[],
        activities: const <ActivityRow>[],
        loaded: false,
      ),
      clearError: true,
    );
    if (id.isEmpty) {
      return;
    }
    await _loadStructureTypes(id);
  }

  Future<void> selectStructureType(String structureType) async {
    final String type = structureType.trim();
    final String contractId = state.query.contractId.trim();
    state = state.copyWith(
      query: state.query.copyWith(structureType: type, structure: ''),
      snapshot: state.snapshot.copyWith(
        structures: const <ActivityRegisterOption>[],
        activities: const <ActivityRow>[],
        loaded: false,
      ),
      clearError: true,
    );
    if (type.isEmpty || contractId.isEmpty) {
      return;
    }
    await _loadStructures(contractId: contractId, structureType: type);
  }

  void selectStructure(String structure) {
    state = state.copyWith(
      query: state.query.copyWith(structure: structure.trim()),
      snapshot: state.snapshot.copyWith(
        activities: const <ActivityRow>[],
        loaded: false,
      ),
      clearError: true,
    );
  }

  void setSearch(String value) {
    final String search = value.trim();
    if (search == state.query.search) {
      return;
    }
    state = state.copyWith(query: state.query.copyWith(search: search));
  }

  void clearFilters() {
    state = state.copyWith(
      query: const ActivityRegisterListQuery(),
      snapshot: state.snapshot.copyWith(
        structureTypes: const <ActivityRegisterOption>[],
        structures: const <ActivityRegisterOption>[],
        activities: const <ActivityRow>[],
        loaded: false,
      ),
      clearError: true,
    );
  }

  Future<void> loadActivities() async {
    final ActivityRegisterListQuery query = state.query;
    if (!query.canLoad) {
      state = state.copyWith(
        error: StateError('Project and Contract are required.'),
      );
      return;
    }
    final int ticket = ++_ticket;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final List<ActivityRow> activities = await _source.fetchActivities(
        contractId: query.contractId,
        structureType: query.structureType,
        structure: query.structure,
      );
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(activities: activities, loaded: true),
        loading: false,
        clearError: true,
      );
    } on Object catch (error) {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> reloadAfterMutation() => loadActivities();

  Future<void> _loadStructureTypes(String contractId) async {
    final int ticket = ++_ticket;
    state = state.copyWith(loadingFilters: true);
    try {
      final List<ActivityRegisterOption> types = await _source
          .fetchStructureTypes(contractId);
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(structureTypes: types),
        loadingFilters: false,
      );
    } on Object {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(
          structureTypes: const <ActivityRegisterOption>[],
        ),
        loadingFilters: false,
      );
    }
  }

  Future<void> _loadStructures({
    required String contractId,
    required String structureType,
  }) async {
    final int ticket = ++_ticket;
    state = state.copyWith(loadingFilters: true);
    try {
      final List<ActivityRegisterOption> structures = await _source
          .fetchStructures(
            contractId: contractId,
            structureType: structureType,
          );
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(structures: structures),
        loadingFilters: false,
      );
    } on Object {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: state.snapshot.copyWith(
          structures: const <ActivityRegisterOption>[],
        ),
        loadingFilters: false,
      );
    }
  }
}

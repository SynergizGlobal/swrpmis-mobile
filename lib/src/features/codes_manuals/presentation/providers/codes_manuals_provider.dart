import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/data/datasources/codes_manuals_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/domain/codes_manuals_list.dart';

final codesManualsControllerProvider =
    NotifierProvider.autoDispose<CodesManualsController, CodesManualsState>(
      CodesManualsController.new,
    );

class CodesManualsState {
  const CodesManualsState({
    required this.query,
    required this.snapshot,
    required this.loading,
    required this.error,
  });

  factory CodesManualsState.initial() {
    return const CodesManualsState(
      query: CodesManualsQuery(),
      snapshot: CodesManualsSnapshot.empty,
      loading: true,
      error: null,
    );
  }

  final CodesManualsQuery query;
  final CodesManualsSnapshot snapshot;
  final bool loading;
  final Object? error;

  CodesManualsState copyWith({
    CodesManualsQuery? query,
    CodesManualsSnapshot? snapshot,
    bool? loading,
    Object? error = _keepError,
    bool clearError = false,
  }) {
    return CodesManualsState(
      query: query ?? this.query,
      snapshot: snapshot ?? this.snapshot,
      loading: loading ?? this.loading,
      error: clearError
          ? null
          : identical(error, _keepError)
          ? this.error
          : error,
    );
  }
}

const Object _keepError = Object();

class CodesManualsController extends AutoDisposeNotifier<CodesManualsState> {
  int _ticket = 0;
  int _life = 0;
  bool _disposed = false;

  @override
  CodesManualsState build() {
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
    return CodesManualsState.initial();
  }

  CodesManualsRemoteDataSource get _source =>
      ref.read(codesManualsRemoteDataSourceProvider);

  void setType(String value) {
    _apply(state.query.copyWith(type: value, page: 1));
  }

  void setDiscipline(String value) {
    _apply(state.query.copyWith(discipline: value, page: 1));
  }

  void setSort(String value) {
    _apply(state.query.copyWith(sort: value, page: 1));
  }

  void setSearch(String value) {
    final String search = value.trim();
    if (search == state.query.search) {
      return;
    }
    state = state.copyWith(
      query: state.query.copyWith(search: search, page: 1),
      loading: true,
      clearError: true,
    );
    load();
  }

  void setPage(int page) {
    if (page < 1 || page == state.query.page) {
      return;
    }
    state = state.copyWith(
      query: state.query.copyWith(page: page),
      loading: true,
      clearError: true,
    );
    load();
  }

  void setPageSize(int pageSize) {
    if (pageSize < 1 || pageSize == state.query.pageSize) {
      return;
    }
    state = state.copyWith(
      query: state.query.copyWith(pageSize: pageSize, page: 1),
      loading: true,
      clearError: true,
    );
    load();
  }

  void clearFilters() {
    _apply(
      state.query.copyWith(
        type: '',
        discipline: '',
        sort: CodesManualsQuery.titleAsc,
        search: '',
        page: 1,
      ),
    );
  }

  void _apply(CodesManualsQuery query) {
    state = state.copyWith(
      query: query,
      snapshot: CodesManualsSnapshot.empty,
      loading: true,
      clearError: true,
    );
    load();
  }

  Future<void> load() async {
    final int ticket = ++_ticket;
    final CodesManualsQuery query = state.query;
    try {
      final CodesManualsSnapshot snapshot = await _source.fetchList(query);
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: snapshot,
        loading: false,
        clearError: true,
      );
    } on Object catch (error) {
      if (_disposed || ticket != _ticket) {
        return;
      }
      state = state.copyWith(
        snapshot: CodesManualsSnapshot.empty,
        loading: false,
        error: error,
      );
    }
  }

  Future<CodesManualsUploadResult> upload(
    CodesManualsUploadRequest request,
  ) {
    return _source.upload(request);
  }
}

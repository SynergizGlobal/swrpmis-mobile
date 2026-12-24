import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_reads.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/rfi/data/datasources/rfi_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_category_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_list_item.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_list_kind.dart';

final rfiListProvider = FutureProvider.family<List<RfiListItem>, RfiListKind>((
  ref,
  RfiListKind kind,
) {
  if (ref.watch(offlineModeProvider)) {
    ref.watch(draftsRevisionProvider);
    return OfflineReads.rfiList(ref.read, kind);
  }
  return ref.watch(rfiRemoteDataSourceProvider).fetchList(kind);
});

final rfiCategoryAccessProvider = FutureProvider.autoDispose
    .family<RfiCategoryAccess?, RfiListKind>((ref, RfiListKind kind) {
      final String? category = switch (kind) {
        RfiListKind.work => 'WORK',
        RfiListKind.material => null,
        RfiListKind.quality => 'QUALITY_OR_SAFETY',
      };
      if (category == null) {
        return Future<RfiCategoryAccess?>.value();
      }
      if (ref.watch(offlineModeProvider)) {
        return OfflineReads.categoryAccess(ref.read, category);
      }
      return ref
          .watch(rfiRemoteDataSourceProvider)
          .fetchCategoryAccess(category);
    });

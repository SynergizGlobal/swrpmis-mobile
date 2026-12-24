import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_dashboard_counts.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_home_access.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_dashboard_card.dart';

/// Home-access + counts for the RFI dashboard.
class RfiDashboardSnapshot {
  const RfiDashboardSnapshot({required this.access, required this.counts});

  final RfiHomeAccess access;
  final RfiDashboardCounts counts;

  /// Cards whose `cardAccess[key]` is true, in display order.
  List<RfiDashboardCardTarget> get visibleCards {
    return RfiDashboardCardTarget.all
        .where((RfiDashboardCardTarget card) => access.allows(card.accessKey))
        .toList(growable: false);
  }

  int countFor(RfiDashboardCardTarget card) => counts.countForLabel(card.label);
}

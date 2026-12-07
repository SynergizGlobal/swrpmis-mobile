import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_reads.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';

/// Compact "As of {sync time}" line. Hidden while the app is online.
class OfflineAsOfLine extends ConsumerWidget {
  const OfflineAsOfLine({super.key, required this.module});

  final String module;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(offlineModeProvider)) {
      return const SizedBox.shrink();
    }
    final String userId =
        ref.watch(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    return FutureBuilder<DateTime?>(
      future: userId.isEmpty
          ? Future<DateTime?>.value()
          : OfflineReads.syncedAt(ref.read, module),
      builder: (BuildContext context, AsyncSnapshot<DateTime?> snap) {
        final DateTime? at = snap.data;
        final String when = at == null
            ? 'not synced'
            : DateFormat('d MMM yyyy, HH:mm').format(at.toLocal());
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'As of $when',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        );
      },
    );
  }
}

String offlineSyncedLabel(DateTime? at) {
  if (at == null) {
    return 'not synced';
  }
  return DateFormat('d MMM yyyy, HH:mm').format(at.toLocal());
}

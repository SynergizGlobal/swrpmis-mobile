import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/app/theme/app_theme.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_labels.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/widgets/rfi_content_loader.dart';

class ActivityRegisterRevisionsPage extends ConsumerStatefulWidget {
  const ActivityRegisterRevisionsPage({super.key, required this.activityId});

  static const String routeName = 'forms-activity-register-revisions';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId/revisions';
  }

  final int activityId;

  @override
  ConsumerState<ActivityRegisterRevisionsPage> createState() =>
      _ActivityRegisterRevisionsPageState();
}

class _ActivityRegisterRevisionsPageState
    extends ConsumerState<ActivityRegisterRevisionsPage> {
  List<ActivityRevision> _revisions = const <ActivityRevision>[];
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<ActivityRevision> revisions = await ref
          .read(activityRegisterRemoteDataSourceProvider)
          .fetchRevisions(widget.activityId);
      if (!mounted) {
        return;
      }
      setState(() {
        _revisions = revisions;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revisions')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RfiContentLoader(loading: _loading),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _error is DioException
                    ? userFriendlyErrorMessage(_error! as DioException)
                    : _error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (!_loading && _revisions.isEmpty) {
      return const Center(child: Text('No revisions recorded.'));
    }
    final AppPalette palette = AppPalette.of(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: _revisions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        final ActivityRevision revision = _revisions[index];
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.cardSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      'R${revision.revisionNo}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.fieldFill,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.borderSubtle),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          activityRegisterRevisionActionLabel(revision.action),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      activityRegisterDisplayDateTime(revision.changedAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  revision.changedBy.isEmpty ? '—' : revision.changedBy,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (revision.reason.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    revision.reason,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.mutedText,
                      height: 1.35,
                    ),
                  ),
                ],
                if (revision.changes.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  for (final ActivityRevisionChange change in revision.changes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            TextSpan(
                              text: '${change.field}: ',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(
                              text: activityRegisterDisplayValue(
                                change.oldValue,
                              ),
                            ),
                            const TextSpan(text: ' → '),
                            TextSpan(
                              text: activityRegisterDisplayValue(
                                change.newValue,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

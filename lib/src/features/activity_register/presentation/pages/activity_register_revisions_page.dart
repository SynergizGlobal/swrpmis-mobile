import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_revisions_dialog.dart';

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
  ActivityRow? _activity;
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
      final ActivityRegisterRemoteDataSource source = ref.read(
        activityRegisterRemoteDataSourceProvider,
      );
      // Subtitle fields are not on the revisions payload. The list row supplies
      // them from the menu; this route only has an id, so it also reads the
      // activity with the existing detail endpoint.
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchActivity(widget.activityId),
        source.fetchRevisions(widget.activityId),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _activity = results[0] as ActivityRow;
        _revisions = results[1] as List<ActivityRevision>;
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
    if (_loading) {
      return const Scaffold(body: AppFullscreenLoader());
    }
    final Object? error = _error;
    final ActivityRow? activity = _activity;
    if (error != null || activity == null) {
      final String message = error is DioException
          ? activityRegisterDialogMessage(error)
          : (error?.toString() ?? 'Activity revisions missing.');
      return Scaffold(
        appBar: AppBar(title: const Text(activityRegisterRevisionsTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _load, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: ActivityRegisterRevisionsPanel(
          activity: activity,
          revisions: _revisions,
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

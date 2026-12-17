import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_view_dialog.dart';

class ActivityRegisterViewPage extends ConsumerStatefulWidget {
  const ActivityRegisterViewPage({super.key, required this.activityId});

  static const String routeName = 'forms-activity-register-view';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId';
  }

  final int activityId;

  @override
  ConsumerState<ActivityRegisterViewPage> createState() =>
      _ActivityRegisterViewPageState();
}

class _ActivityRegisterViewPageState
    extends ConsumerState<ActivityRegisterViewPage> {
  ActivityRow? _activity;
  List<ActivityLinkedRfi> _rfis = const <ActivityLinkedRfi>[];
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
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchActivity(widget.activityId),
        source.fetchLinkedRfis(widget.activityId),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _activity = results[0] as ActivityRow;
        _rfis = results[1] as List<ActivityLinkedRfi>;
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
    if (error != null || _activity == null) {
      final String message = error is DioException
          ? activityRegisterDialogMessage(error)
          : (error?.toString() ?? 'Activity details missing.');
      return Scaffold(
        appBar: AppBar(title: const Text(activityRegisterViewTitle)),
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
        child: ActivityRegisterViewPanel(
          activity: _activity!,
          rfis: _rfis,
          onClose: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
  }
}

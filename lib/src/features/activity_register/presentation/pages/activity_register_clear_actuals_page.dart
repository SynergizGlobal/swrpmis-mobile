import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/data/datasources/activity_register_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/domain/activity_register_models.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_clear_actuals_dialog.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';

/// Deep-link / route entry that opens the Clear Actuals dialog.
class ActivityRegisterClearActualsPage extends ConsumerStatefulWidget {
  const ActivityRegisterClearActualsPage({super.key, required this.activityId});

  static const String routeName = 'forms-activity-register-clear-actuals';

  static String locationFor(int activityId) {
    return '/module/activity-register/activity/$activityId/clear-actuals';
  }

  final int activityId;

  @override
  ConsumerState<ActivityRegisterClearActualsPage> createState() =>
      _ActivityRegisterClearActualsPageState();
}

class _ActivityRegisterClearActualsPageState
    extends ConsumerState<ActivityRegisterClearActualsPage> {
  bool _started = false;
  bool _blocking = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_run);
  }

  Future<void> _run() async {
    if (_started) {
      return;
    }
    _started = true;
    final ActivityRegisterRemoteDataSource source = ref.read(
      activityRegisterRemoteDataSourceProvider,
    );
    setState(() => _blocking = true);
    final ActivityRow activity;
    final List<ActivityClearableRfi> rfis;
    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        source.fetchActivity(widget.activityId),
        source.fetchClearableRfis(widget.activityId),
      ]);
      activity = results[0] as ActivityRow;
      rfis = results[1] as List<ActivityClearableRfi>;
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _blocking = false);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Unable to load clearable RFIs',
        message: error is DioException
            ? activityRegisterDialogMessage(error)
            : error.toString(),
      );
      if (mounted) {
        context.pop();
      }
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _blocking = false);
    final ActivityRegisterClearActualsRequest? request =
        await showActivityRegisterClearActualsDialog(
          context,
          activity: activity,
          rfis: rfis,
        );
    if (!mounted) {
      return;
    }
    if (request == null) {
      context.pop();
      return;
    }
    setState(() => _blocking = true);
    try {
      final String message = await source.clearActuals(
        activityId: widget.activityId,
        clearType: request.clearType,
        keys: request.keys,
        reason: request.reason,
      );
      if (!mounted) {
        return;
      }
      setState(() => _blocking = false);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.success,
        title: 'Actuals cleared',
        message: message,
      );
      if (mounted) {
        context.pop(true);
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _blocking = false);
      await AppDialog.show(
        context,
        variant: AppDialogVariant.error,
        title: 'Unable to clear actuals',
        message: error is DioException
            ? activityRegisterDialogMessage(error)
            : error.toString(),
      );
      if (mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _blocking ? const AppFullscreenLoader() : const SizedBox.expand(),
    );
  }
}

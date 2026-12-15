import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_list_scaffold.dart';
import 'package:swr_pmis_mobile/src/features/activity_register/presentation/widgets/activity_register_list_view.dart';

class ActivityRegisterPage extends StatelessWidget {
  const ActivityRegisterPage({super.key});

  static const String routeName = 'forms-activity-register';
  static const String routePath = '/module/activity-register';

  @override
  Widget build(BuildContext context) {
    return AppListScaffold(
      appBar: AppBar(title: const Text('Activity Register')),
      body: const ActivityRegisterListView(),
    );
  }
}

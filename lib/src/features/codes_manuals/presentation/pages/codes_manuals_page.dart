import 'package:flutter/material.dart';
import 'package:swr_pmis_mobile/src/core/navigation/app_system_back.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_list_scaffold.dart';
import 'package:swr_pmis_mobile/src/features/codes_manuals/presentation/widgets/codes_manuals_list_view.dart';

class CodesManualsPage extends StatelessWidget {
  const CodesManualsPage({super.key});

  static const String routeName = 'more-codes-manuals';
  static const String routePath = '/module/codes-manuals';

  @override
  Widget build(BuildContext context) {
    return AppListScaffold(
      appBar: AppBar(
        title: const Text('Codes & Manuals'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => AppSystemBack.invoke(context),
        ),
      ),
      body: const CodesManualsListView(),
    );
  }
}

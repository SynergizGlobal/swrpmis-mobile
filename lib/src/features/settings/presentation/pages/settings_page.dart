import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/app/theme/theme_mode_provider.dart';
import 'package:swr_pmis_mobile/src/core/config/environment.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_hosts.dart';
import 'package:swr_pmis_mobile/src/features/offline/presentation/offline_sync_page.dart';
import 'package:swr_pmis_mobile/src/features/settings/presentation/pages/privacy_policy_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const String routeName = 'settings';
  static const String routePath = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  title: const Text('System default'),
                  subtitle: const Text('Follow the phone light/dark setting'),
                  trailing: mode == ThemeMode.system
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setMode(ThemeMode.system),
                ),
                ListTile(
                  title: const Text('Light'),
                  trailing: mode == ThemeMode.light
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setMode(ThemeMode.light),
                ),
                ListTile(
                  title: const Text('Dark'),
                  trailing: mode == ThemeMode.dark
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setMode(ThemeMode.dark),
                ),
              ],
            ),
          ),
          if (Environment.isQa) ...<Widget>[
            const SizedBox(height: 24),
            Text(
              'API environment',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                title: const Text('QA'),
                subtitle: Text(ApiHosts.qaBaseUrl),
                trailing: const Icon(Icons.lock_outline_rounded),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                'Set in lib/main.dart via Environment.init(Env.qa) or '
                'Environment.init(Env.prod), then rebuild — same as WR/WCR.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Offline',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Offline work'),
              subtitle: const Text(
                'Download required data for offline field/site or upload field/site data to Server',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.pushNamed(OfflineSyncPage.routeName),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Legal',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Privacy Policy'),
              subtitle: const Text('Permissions and how we use data'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.pushNamed(PrivacyPolicyPage.routeName),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swr_pmis_mobile/firebase_options.dart';
import 'package:swr_pmis_mobile/src/app/app.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config.dart';
import 'package:swr_pmis_mobile/src/app/config/app_config_controller.dart';
import 'package:swr_pmis_mobile/src/core/config/shared_prefs_provider.dart';
import 'package:swr_pmis_mobile/src/core/firebase/firebase_initializer.dart';
import 'package:swr_pmis_mobile/src/core/firebase/remote_config_initializer.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/core/notifications/fcm_background_handler.dart';

/// Hard ceiling so a hung native plugin cannot leave the launch screen forever.
const Duration _bootstrapStepTimeout = Duration(seconds: 10);

Future<void> bootstrap(AppConfig config) async {
  await runAppWithCrashlyticsZone(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Fail open: never block the first frame on Firebase / Remote Config.
    await _bestEffort('Firebase.initializeApp', initializeFirebase());
    if (DefaultFirebaseOptions.isConfigured) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
    await _bestEffort(
      'RemoteConfig.initialize',
      RemoteConfigInitializer.initialize(),
    );

    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        sharedPrefsProvider.overrideWithValue(prefs),
        appConfigProvider.overrideWithValue(config),
      ],
    );

    await container
        .read(sessionCookieManagerProvider.future)
        .timeout(_bootstrapStepTimeout);

    runApp(UncontrolledProviderScope(container: container, child: const App()));
  });
}

Future<void> _bestEffort(String label, Future<void> future) async {
  try {
    await future.timeout(_bootstrapStepTimeout);
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint('Bootstrap step skipped ($label): $error\n$stackTrace');
    }
  }
}

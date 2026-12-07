import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:swr_pmis_mobile/src/core/firebase/firebase_initializer.dart';
import 'package:swr_pmis_mobile/src/core/network/dio_client.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/network/session_cookie_manager.dart';
import 'package:swr_pmis_mobile/src/core/notifications/device_token_sync.dart';
import 'package:swr_pmis_mobile/src/core/notifications/notification_tray_clearer.dart';
import 'package:swr_pmis_mobile/src/core/notifications/pending_notification_location.dart';
import 'package:swr_pmis_mobile/src/core/result/failure.dart';
import 'package:swr_pmis_mobile/src/core/result/result.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:swr_pmis_mobile/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/entities/auth_session.dart';
import 'package:swr_pmis_mobile/src/features/auth/domain/usecases/login_usecase.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/providers/auth_token_provider.dart';

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<AuthSession?>>((ref) {
      return AuthController(
        ref,
        ref.watch(loginUseCaseProvider),
        ref.watch(authLocalDataSourceProvider),
        ref.watch(authRemoteDataSourceProvider),
        ref.watch(deviceTokenSyncProvider),
      );
    });

class AuthController extends StateNotifier<AsyncValue<AuthSession?>> {
  AuthController(
    this._ref,
    this._loginUseCase,
    this._local,
    this._remote,
    this._deviceTokenSync,
  ) : super(const AsyncData<AuthSession?>(null));

  final Ref _ref;
  final LoginUseCase _loginUseCase;
  final AuthLocalDataSource _local;
  final AuthRemoteDataSource _remote;
  final DeviceTokenSync _deviceTokenSync;
  bool _autoLoginAttempted = false;

  /// True after [tryAutoLoginIfRemembered] has run once this session.
  bool get hasAttemptedAutoLogin => _autoLoginAttempted;

  void _syncAuthToken(AuthSession? session) {
    final String token = session?.token.trim() ?? '';
    _ref.read(authTokenProvider.notifier).state = token.isEmpty ? null : token;
    _ref.read(swrSessionActiveProvider.notifier).state = session != null;
  }

  void _syncDeviceTokens() {
    unawaited(_deviceTokenSync.ensureSessionAndRegister());
  }

  Future<Failure?> tryAutoLoginIfRemembered() async {
    if (_autoLoginAttempted) {
      return null;
    }
    _autoLoginAttempted = true;
    final AuthLocalSnapshot snap = await _local.readSnapshot();
    final String userId = snap.userId?.trim() ?? '';
    final String password = snap.password ?? '';
    if (!snap.rememberMe || userId.isEmpty || password.isEmpty) {
      return null;
    }
    return login(userId: userId, password: password, rememberMe: true);
  }

  Future<Failure?> login({
    required String userId,
    required String password,
    required bool rememberMe,
  }) async {
    state = const AsyncLoading<AuthSession?>();
    final SessionCookieManager cookieManager = await _ref.read(
      sessionCookieManagerProvider.future,
    );
    await cookieManager.clearSessionCookies();
    final Result<AuthSession> result = await _loginUseCase(
      userId: userId,
      password: password,
    );
    return result.fold<Future<Failure?>>(
      (Failure failure) async {
        state = const AsyncData<AuthSession?>(null);
        _syncAuthToken(null);
        return failure;
      },
      (AuthSession session) async {
        state = AsyncData<AuthSession?>(session);
        _syncAuthToken(session);
        unawaited(setCrashlyticsUserId(userId));
        await _local.saveAfterLogin(
          rememberMe: rememberMe,
          userId: userId,
          password: password,
          session: session,
        );
        final OfflineStore store = await _ref.read(offlineStoreProvider.future);
        await store.saveSession(session);
        _syncDeviceTokens();
        return null;
      },
    );
  }

  /// Opens the shell from the last online login. Does not call `/login`.
  void restoreOfflineSession(AuthSession session) {
    _autoLoginAttempted = true;
    state = AsyncData<AuthSession?>(session);
    _syncAuthToken(session);
  }

  /// Fresh cookie for sync. Keeps the current session and drafts if it fails.
  Future<Failure?> reloginForSync() async {
    final AuthSession? previous = state.valueOrNull;
    final AuthLocalSnapshot snap = await _local.readSnapshot();
    final String userId = snap.userId?.trim() ?? '';
    final String password = snap.password ?? '';
    if (!snap.rememberMe || userId.isEmpty || password.isEmpty) {
      return const Failure(
        'Saved password is missing. Sign in online, then sync again.',
      );
    }
    final SessionCookieManager cookieManager = await _ref.read(
      sessionCookieManagerProvider.future,
    );
    await cookieManager.clearSessionCookies();
    final Result<AuthSession> result = await _loginUseCase(
      userId: userId,
      password: password,
    );
    return result.fold<Future<Failure?>>(
      (Failure failure) async {
        if (previous != null) {
          state = AsyncData<AuthSession?>(previous);
          _syncAuthToken(previous);
        }
        return failure;
      },
      (AuthSession session) async {
        state = AsyncData<AuthSession?>(session);
        _syncAuthToken(session);
        await _local.saveAfterLogin(
          rememberMe: true,
          userId: userId,
          password: password,
          session: session,
        );
        final OfflineStore store = await _ref.read(offlineStoreProvider.future);
        await store.saveSession(session);
        return null;
      },
    );
  }

  Future<void> logout() async {
    _ref.read(pendingNotificationNavProvider.notifier).state = null;
    unawaited(NotificationTrayClearer.clearAll());
    await _deviceTokenSync.deactivate();
    if (!_ref.read(offlineModeProvider)) {
      try {
        await _remote.logoutSession();
      } catch (_) {}
    }
    try {
      final cookieManager = await _ref.read(
        sessionCookieManagerProvider.future,
      );
      await cookieManager.clearSessionCookies();
    } catch (_) {}
    await _local.clearAll();
    _syncAuthToken(null);
    unawaited(setCrashlyticsUserId(null));
    state = const AsyncData<AuthSession?>(null);
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_database.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_modules.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_store.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_sync.dart';
import 'package:swr_pmis_mobile/src/core/offline/offline_as_of.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_dialog.dart';
import 'package:swr_pmis_mobile/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/entities/rfi_inspection_row.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/providers/rfi_section_launch.dart';
import 'package:swr_pmis_mobile/src/features/rfi/presentation/rfi_inspection_start.dart';
import 'package:swr_pmis_mobile/src/features/rfi/domain/rfi_menu.dart';

class OfflineSyncPage extends ConsumerStatefulWidget {
  const OfflineSyncPage({super.key});

  static const String routeName = 'offline-sync';
  static const String routePath = '/offline-sync';

  @override
  ConsumerState<OfflineSyncPage> createState() => _OfflineSyncPageState();
}

class _OfflineSyncPageState extends ConsumerState<OfflineSyncPage> {
  bool _busy = false;
  String _status = '';
  List<OfflineModuleResult> _modules = const <OfflineModuleResult>[];
  List<OfflineDraftResult> _uploaded = const <OfflineDraftResult>[];
  bool _packReady = false;
  int _openDraftCount = 0;
  bool _gateReady = false;
  bool _anyPackSuccess = false;
  DateTime? _lastSyncedAt;
  List<String> _missingModules = const <String>[];
  List<String> _failedModules = const <String>[];
  int _jobCompleted = 0;
  int _jobTotal = 0;
  int _jobCurrent = 0;
  String _jobStep = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshGate();
      }
    });
  }

  Future<void> _refreshGate() async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    if (userId.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        _packReady = false;
        _openDraftCount = 0;
        _anyPackSuccess = false;
        _lastSyncedAt = null;
        _missingModules = const <String>[];
        _failedModules = const <String>[];
        _gateReady = true;
      });
      return;
    }
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    final bool ready = await store.packReady(userId);
    final int count = await store.openDraftCount(userId);
    final List<SyncMeta> rows = await store.metas(userId);
    final Map<String, SyncMeta> byModule = <String, SyncMeta>{
      for (final SyncMeta row in rows) row.module: row,
    };
    bool anySuccess = false;
    DateTime? latest;
    final List<String> missing = <String>[];
    final List<String> failed = <String>[];
    for (final String module in OfflineModules.pack) {
      final SyncMeta? row = byModule[module];
      final String label = OfflineModules.packLabels[module] ?? module;
      final DateTime? at = row?.lastSuccessAt;
      if (at != null) {
        anySuccess = true;
        if (latest == null || at.isAfter(latest)) {
          latest = at;
        }
      }
      if ((row?.lastError ?? '').trim().isNotEmpty) {
        failed.add(label);
      } else if (row == null || at == null) {
        missing.add(label);
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _packReady = ready;
      _openDraftCount = count;
      _anyPackSuccess = anySuccess;
      _lastSyncedAt = latest;
      _missingModules = missing;
      _failedModules = failed;
      _gateReady = true;
    });
  }

  Future<void> _explainDownloadFirst() async {
    if (!mounted) {
      return;
    }
    await AppDialog.show(
      context,
      variant: AppDialogVariant.info,
      title: 'Download required data first',
      message:
          'Download required data for offline field/site while online. Offline mode stays off until every module succeeds.',
    );
  }

  void _applyProgress(OfflineSyncProgress progress) {
    if (!mounted) {
      return;
    }
    setState(() {
      _jobCompleted = progress.completed;
      _jobTotal = progress.total;
      _jobCurrent = progress.current;
      _jobStep = progress.step;
      final OfflineModuleResult? module = progress.module;
      if (module != null) {
        _modules = <OfflineModuleResult>[..._modules, module];
      }
      final OfflineDraftResult? draft = progress.draft;
      if (draft != null) {
        _uploaded = <OfflineDraftResult>[..._uploaded, draft];
      }
    });
  }

  void _clearJobProgress() {
    _jobCompleted = 0;
    _jobTotal = 0;
    _jobCurrent = 0;
    _jobStep = '';
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _status = '';
      _modules = const <OfflineModuleResult>[];
      _clearJobProgress();
      _jobTotal = OfflineModules.pack.length;
      _jobCurrent = 1;
      _jobStep =
          'Downloading ${OfflineModules.packLabels[OfflineModules.pack.first]}';
    });
    try {
      final List<OfflineModuleResult> results = await ref
          .read(offlineSyncProvider)
          .download(onProgress: _applyProgress);
      if (!mounted) {
        return;
      }
      setState(() {
        _modules = results;
        _status = results.every((OfflineModuleResult row) => row.ok)
            ? 'Download finished. Offline mode is ready.'
            : 'Download finished with errors. Offline mode is not ready.';
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _status = error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _clearJobProgress();
        });
        await _refreshGate();
      }
    }
  }

  Future<void> _upload() async {
    setState(() {
      _busy = true;
      _status = '';
      _uploaded = const <OfflineDraftResult>[];
      _clearJobProgress();
      _jobStep = 'Uploading field/site data…';
    });
    try {
      final List<OfflineDraftResult> results = await ref
          .read(offlineSyncProvider)
          .upload(onProgress: _applyProgress);
      if (!mounted) {
        return;
      }
      setState(() {
        _uploaded = results;
        _status = results.isEmpty
            ? 'No field/site data to upload.'
            : 'Upload finished.';
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _status = error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _clearJobProgress();
        });
        await _refreshGate();
      }
    }
  }

  Future<void> _toggle(bool next) async {
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    final OfflineStore store = await ref.read(offlineStoreProvider.future);
    if (next) {
      final bool ready = userId.isEmpty ? false : await store.packReady(userId);
      final SessionSnapshot? snapshot = await store.latestSession();
      if (!ready || snapshot == null) {
        await _explainDownloadFirst();
        return;
      }
    }
    await store.setOfflineMode(next);
    ref.read(offlineModeProvider.notifier).state = next;
  }

  Future<void> _openFailed(OfflineDraftResult result) async {
    if (result.module == OfflineModules.draftWorkCreate ||
        result.module == OfflineModules.draftMaterialCreate ||
        result.module == OfflineModules.draftQualityCreate) {
      return;
    }
    if (result.module == OfflineModules.draftValidation) {
      ref.read(rfiCurrentSectionProvider.notifier).select(RfiMenuId.validation);
      if (mounted) {
        context.go('/rfi');
      }
      return;
    }
    final int? id = int.tryParse(result.serverRfiId);
    if (id == null || !mounted) {
      return;
    }
    final String userId =
        ref.read(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    String category = 'WORK';
    if (userId.isNotEmpty) {
      final OfflineStore store = await ref.read(offlineStoreProvider.future);
      final Draft? draft = await store.openDraft(
        userId: userId,
        module: result.module,
        serverRfiId: result.serverRfiId,
      );
      if (draft != null) {
        final Object? payload = jsonDecode(draft.payloadJson);
        if (payload is Map && payload['rfiCategory'] != null) {
          final String stored = '${payload['rfiCategory']}'.trim();
          if (stored.isNotEmpty) {
            category = stored;
          }
        }
      }
    }
    if (!mounted) {
      return;
    }
    await startRfiInspectionFlow(
      context: context,
      ref: ref,
      row: RfiInspectionRow(
        id: id,
        rfiId: result.serverRfiId,
        rfiCategory: category,
        projectName: '',
        contractName: '',
        structure: '',
        structureType: '',
        element: '',
        description: '',
        contractor: '',
        assignedPersonClient: '',
        dateOfSubmission: '',
        dateOfInspection: '',
        timeOfInspection: '',
        contractorSubmittedOn: '',
        measurementType: '',
        totalQty: null,
        status: '',
        inspectionStatus: '',
        action: '',
      ),
      offline: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool offline = ref.watch(offlineModeProvider);
    final String userId =
        ref.watch(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    ref.listen<int>(draftsRevisionProvider, (int? previous, int next) {
      _refreshGate();
    });
    ref.listen(authControllerProvider, (_, _) {
      _refreshGate();
    });
    final bool signedIn = userId.isNotEmpty;
    final bool canDownload = !_busy && !offline && signedIn;
    final bool canTurnOfflineOn = _gateReady && _packReady;
    final bool canToggle = !_busy && (offline || canTurnOfflineOn);
    final bool canUpload =
        !_busy && !offline && signedIn && _gateReady && _openDraftCount > 0;
    final TextStyle? reasonStyle = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      appBar: AppBar(title: const Text('Offline work')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        children: <Widget>[
          if (_gateReady && _packReady)
            Text('Last synced ${offlineSyncedLabel(_lastSyncedAt)}')
          else if (_gateReady && _anyPackSuccess) ...<Widget>[
            const Text('Download incomplete'),
            if (_missingModules.isNotEmpty)
              Text(
                'Missing: ${_missingModules.join(', ')}',
                style: reasonStyle,
              ),
            if (_failedModules.isNotEmpty)
              Text('Failed: ${_failedModules.join(', ')}', style: reasonStyle),
          ] else if (_gateReady)
            const Text('Not downloaded'),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: !offline && !canToggle && !_busy
                ? _explainDownloadFirst
                : null,
            child: Row(
              children: <Widget>[
                const Expanded(child: Text('Offline mode')),
                IgnorePointer(
                  ignoring: !canToggle,
                  child: Switch(
                    value: offline,
                    onChanged: canToggle ? _toggle : null,
                  ),
                ),
              ],
            ),
          ),
          if (!offline && !canTurnOfflineOn)
            Text('Download required data first.', style: reasonStyle),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: canDownload ? _download : null,
            child: const Text(
              'Download required data for offline field/site',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: canUpload ? _upload : null,
            child: const Text(
              'Upload field/site data to Server',
              textAlign: TextAlign.center,
            ),
          ),
          if (signedIn && !offline && _gateReady && _openDraftCount == 0)
            Text('No field/site data to upload.', style: reasonStyle),
          if (_busy) ...<Widget>[
            const SizedBox(height: 8),
            if (_jobTotal > 0) ...<Widget>[
              LinearProgressIndicator(value: _jobCompleted / _jobTotal),
              const SizedBox(height: 4),
              Text(
                '${((_jobCompleted * 100) / _jobTotal).round()}% · $_jobCurrent of $_jobTotal',
              ),
            ],
            if (_jobStep.isNotEmpty) Text(_jobStep),
          ],
          if (_status.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(_status),
          ],
          for (final OfflineModuleResult row in _modules)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(row.label),
              subtitle: Text(row.ok ? 'Saved' : (row.error ?? 'Failed')),
              trailing: Icon(
                row.ok ? Icons.check_circle : Icons.error_outline,
                color: row.ok
                    ? const Color(0xFF198754)
                    : const Color(0xFFC1121F),
              ),
            ),
          if (_uploaded.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text('Drafts', style: Theme.of(context).textTheme.titleSmall),
            for (final OfflineDraftResult row in _uploaded)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${row.ok ? 'Synced' : 'Failed'} · RFI ${row.serverRfiId}',
                ),
                subtitle: Text(row.message),
                onTap: row.ok ? null : () => _openFailed(row),
              ),
          ],
          const SizedBox(height: 8),
          _OpenDrafts(onOpen: _openFailed),
        ],
      ),
    );
  }
}

class _OpenDrafts extends ConsumerWidget {
  const _OpenDrafts({required this.onOpen});

  final Future<void> Function(OfflineDraftResult result) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String userId =
        ref.watch(authControllerProvider).valueOrNull?.userId.trim() ?? '';
    ref.watch(draftsRevisionProvider);
    if (userId.isEmpty) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<List<Draft>>(
      future: ref
          .read(offlineStoreProvider.future)
          .then((OfflineStore store) => store.openDrafts(userId)),
      builder: (BuildContext context, AsyncSnapshot<List<Draft>> snap) {
        final List<Draft> drafts = snap.data ?? const <Draft>[];
        if (drafts.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'On this phone',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final Draft draft in drafts)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${_label(draft.state)} · ${_draftTitle(draft)}'),
                subtitle: Text(
                  (draft.serverMessage ?? '').isEmpty
                      ? draft.module
                      : draft.serverMessage!,
                ),
                onTap: draft.state == 'failed'
                    ? () => onOpen(
                        OfflineDraftResult(
                          clientUuid: draft.clientUuid,
                          module: draft.module,
                          serverRfiId: draft.serverRfiId,
                          ok: false,
                          message: draft.serverMessage ?? '',
                        ),
                      )
                    : null,
              ),
          ],
        );
      },
    );
  }

  static String _draftTitle(Draft draft) {
    if (draft.module == OfflineModules.draftWorkCreate) {
      return 'Work RFI create';
    }
    if (draft.module == OfflineModules.draftMaterialCreate) {
      return 'Material RFI create';
    }
    if (draft.module == OfflineModules.draftQualityCreate) {
      return 'Quality RFI create';
    }
    return 'RFI ${draft.serverRfiId}';
  }

  static String _label(String state) {
    return switch (state) {
      'failed' => 'Failed',
      'pending' => 'Pending',
      'synced' => 'Synced',
      _ => 'Draft',
    };
  }
}

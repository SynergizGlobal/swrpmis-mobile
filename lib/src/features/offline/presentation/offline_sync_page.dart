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

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _status = 'Downloading…';
      _modules = const <OfflineModuleResult>[];
    });
    try {
      final List<OfflineModuleResult> results = await ref
          .read(offlineSyncProvider)
          .download(
            onProgress: (String status) {
              if (mounted) {
                setState(() => _status = status);
              }
            },
          );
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
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _upload() async {
    setState(() {
      _busy = true;
      _status = 'Uploading field/site data…';
      _uploaded = const <OfflineDraftResult>[];
    });
    try {
      final List<OfflineDraftResult> results = await ref
          .read(offlineSyncProvider)
          .upload(
            onProgress: (String status) {
              if (mounted) {
                setState(() => _status = status);
              }
            },
          );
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
        setState(() => _busy = false);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Offline work')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        children: <Widget>[
          FutureBuilder<DateTime?>(
            future: userId.isEmpty
                ? Future<DateTime?>.value()
                : ref
                      .read(offlineStoreProvider.future)
                      .then(
                        (OfflineStore store) => store.latestSuccess(userId),
                      ),
            builder: (BuildContext context, AsyncSnapshot<DateTime?> snap) {
              return Text('Last synced ${offlineSyncedLabel(snap.data)}');
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Expanded(child: Text('Offline mode')),
              Switch(value: offline, onChanged: _busy ? null : _toggle),
            ],
          ),
          FilledButton(
            onPressed: _busy || offline ? null : _download,
            child: const Text(
              'Download required data for offline field/site',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || offline ? null : _upload,
            child: const Text(
              'Upload field/site data to Server',
              textAlign: TextAlign.center,
            ),
          ),
          if (_status.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(_status),
          ],
          if (_busy) const LinearProgressIndicator(),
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

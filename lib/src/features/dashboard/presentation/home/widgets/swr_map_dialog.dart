import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:swr_pmis_mobile/src/core/constants/api_hosts.dart';
import 'package:swr_pmis_mobile/src/core/network/user_friendly_error_message.dart';
import 'package:swr_pmis_mobile/src/core/widgets/app_fullscreen_loader.dart';

Future<void> showSwrMapDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    builder: (BuildContext context) => const SwrMapDialog(),
  );
}

class SwrMapDialog extends StatefulWidget {
  const SwrMapDialog({super.key});

  @override
  State<SwrMapDialog> createState() => _SwrMapDialogState();
}

class _SwrMapDialogState extends State<SwrMapDialog> {
  static const double _zoomStep = 1.25;

  PdfControllerPinch? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _openMap();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openMap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _controller?.dispose();
    _controller = null;

    try {
      final Uint8List bytes = await _downloadMapBytes();
      if (!mounted) {
        return;
      }
      setState(() {
        _controller = PdfControllerPinch(
          document: PdfDocument.openData(bytes),
        );
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is DioException
            ? userFriendlyErrorMessage(error)
            : 'Could not load the SWR map. Check your connection and try again.';
      });
    }
  }

  Future<Uint8List> _downloadMapBytes() async {
    final Response<List<int>> response = await Dio().get<List<int>>(
      ApiHosts.swrSystemMapPdfUrl,
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 30),
      ),
    );
    final List<int>? data = response.data;
    if (data == null || data.isEmpty) {
      throw StateError('Empty map response');
    }
    return Uint8List.fromList(data);
  }

  void _zoomBy(double factor) {
    final PdfControllerPinch? controller = _controller;
    if (controller == null) {
      return;
    }
    try {
      final Rect view = controller.viewRect;
      final Offset center = Offset(view.width / 2, view.height / 2);
      final Matrix4 next = Matrix4.copy(controller.value)
        ..translateByDouble(center.dx, center.dy, 0, 1)
        ..scaleByDouble(factor, factor, 1, 1)
        ..translateByDouble(-center.dx, -center.dy, 0, 1);
      controller.goTo(destination: next);
    } on Object {
      // Controller not ready yet (document still parsing).
    }
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Dialog.fullscreen(
      backgroundColor: colors.surface,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(
          title: const Text('SWR Map'),
          leading: IconButton(
            tooltip: 'Close',
            onPressed: _close,
            icon: const Icon(Icons.close_rounded),
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Zoom out',
              onPressed: _controller == null || _error != null
                  ? null
                  : () => _zoomBy(1 / _zoomStep),
              icon: const Icon(Icons.zoom_out_rounded),
            ),
            IconButton(
              tooltip: 'Zoom in',
              onPressed: _controller == null || _error != null
                  ? null
                  : () => _zoomBy(_zoomStep),
              icon: const Icon(Icons.zoom_in_rounded),
            ),
          ],
        ),
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const AppFullscreenLoader();
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.map_outlined,
                size: 40,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _openMap,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    final PdfControllerPinch controller = _controller!;
    return PdfViewPinch(
      controller: controller,
      backgroundDecoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
      ),
      onDocumentError: (Object error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _error = 'Could not open the SWR map PDF.';
          _controller?.dispose();
          _controller = null;
        });
      },
    );
  }
}

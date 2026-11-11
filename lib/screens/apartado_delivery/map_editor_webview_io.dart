import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_windows/webview_windows.dart';

bool get usaEditorWebIntegrado => Platform.isWindows;

Widget construirEditorWebIntegrado() => const _EditorWebIntegradoWindows();

/// Google Maps no tiene implementación nativa de Flutter para Windows.
/// Esta vista usa WebView2 para mostrar el editor web dentro del admin,
/// manteniendo el mismo mapa, datos y permisos de Firebase.
class _EditorWebIntegradoWindows extends StatefulWidget {
  const _EditorWebIntegradoWindows();

  @override
  State<_EditorWebIntegradoWindows> createState() =>
      _EditorWebIntegradoWindowsState();
}

class _EditorWebIntegradoWindowsState
    extends State<_EditorWebIntegradoWindows> {
  static const _urlMapa = 'https://productores-bojo-admin.web.app/#mapa';
  final _controller = WebviewController();
  StreamSubscription<LoadingState>? _loadingSubscription;
  bool _inicializado = false;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  Future<void> _inicializar() async {
    try {
      final version = await WebviewController.getWebViewVersion();
      if (version == null) {
        throw StateError(
          'Falta Microsoft Edge WebView2 Runtime. Instálalo para usar el mapa.',
        );
      }
      await _controller.initialize();
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      _loadingSubscription = _controller.loadingState.listen((state) {
        if (mounted) setState(() => _cargando = state == LoadingState.loading);
      });
      await _controller.loadUrl(_urlMapa);
      if (mounted) setState(() => _inicializado = true);
    } on PlatformException catch (e) {
      if (mounted) setState(() => _error = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _loadingSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Estudio del mapa')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }
    if (!_inicializado) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estudio del mapa · Mi Bojó'),
        actions: [
          IconButton(
            tooltip: 'Recargar mapa',
            onPressed: _controller.reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          Webview(_controller),
          if (_cargando) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

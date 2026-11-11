import 'package:bojo_mapa/bojo_mapa.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/image_service.dart';
import 'map_editor_webview_stub.dart'
    if (dart.library.io) 'map_editor_webview_io.dart';

class AdminMapaScreen extends StatefulWidget {
  const AdminMapaScreen({super.key});
  @override
  State<AdminMapaScreen> createState() => _AdminMapaScreenState();
}

class _AdminMapaScreenState extends State<AdminMapaScreen> {
  int _sesion = 0;
  final _imagenes = ImageService();

  Future<String?> _subirIconoPng() async {
    final archivo = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png'],
      withData: true,
    );
    final seleccionado = archivo?.files.single;
    if (seleccionado == null) {
      return null;
    }
    final bytes = seleccionado.bytes;
    if (bytes == null || bytes.isEmpty || bytes.length > 3 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El PNG debe pesar menos de 3 MB.')),
        );
      }
      return null;
    }
    // Cloudinary genera una URL HTTPS pública: los clientes solo descargan el PNG.
    return _imagenes.uploadImageToCloudinary(
      XFile.fromData(bytes, name: seleccionado.name, mimeType: 'image/png'),
    );
  }

  Future<void> _acceso() async {
    final conectado = await showDialog<bool>(
      context: context,
      builder: (_) => const _AccesoMapa(),
    );
    if (conectado == true && mounted) setState(() => _sesion++);
  }

  @override
  Widget build(BuildContext context) {
    if (usaEditorWebIntegrado) return construirEditorWebIntegrado();
    return MapaComunitarioScreen(
      sessionVersion: _sesion,
      editor: true,
      apiKey: const String.fromEnvironment('GOOGLE_MAPS_API_KEY'),
      accountAction: IconButton(
        tooltip: 'Conectar cuenta administradora para publicar',
        onPressed: _acceso,
        icon: const Icon(Icons.manage_accounts_outlined),
      ),
      subirIconoPng: _subirIconoPng,
    );
  }
}

class _AccesoMapa extends StatefulWidget {
  const _AccesoMapa();
  @override
  State<_AccesoMapa> createState() => _AccesoMapaState();
}

class _AccesoMapaState extends State<_AccesoMapa> {
  final _correo = TextEditingController(), _clave = TextEditingController();
  bool _ocupado = false;
  String? _error;
  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _correo.text.trim(),
        password: _clave.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _error = 'No se pudo iniciar sesión (${e.code}).');
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Cuenta administradora'),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Usa tu cuenta de Firebase con rol admin en asociados. Puedes dibujar antes de conectarte; publicar requiere ese permiso.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Correo'),
            ),
            TextField(
              controller: _clave,
              obscureText: true,
              onSubmitted: (_) {
                if (!_ocupado) _entrar();
              },
              decoration: const InputDecoration(labelText: 'Contraseña'),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_ocupado) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _ocupado ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _ocupado ? null : _entrar,
        child: const Text('Conectar'),
      ),
    ],
  );
}

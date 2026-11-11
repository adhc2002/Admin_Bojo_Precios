import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/image_service.dart';

class BannersPublicitariosScreen extends StatefulWidget {
  const BannersPublicitariosScreen({super.key});
  @override
  State<BannersPublicitariosScreen> createState() =>
      _BannersPublicitariosScreenState();
}

class _BannersPublicitariosScreenState
    extends State<BannersPublicitariosScreen> {
  final _db = FirebaseFirestore.instance;
  final _imagenes = ImageService();
  List<Map<String, dynamic>> _banners = [];
  bool _cargando = true;
  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final doc = await _db
          .collection('configuracion_app')
          .doc('principal')
          .get();
      _banners = List<Map<String, dynamic>>.from(
        (doc.data()?['fotos_informativas'] as List? ?? []).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _editar({Map<String, dynamic>? actual, int? indice}) async {
    final titulo = TextEditingController(text: actual?['titulo'] ?? '');
    final descripcion = TextEditingController(
      text: actual?['descripcion'] ?? '',
    );
    var url = actual?['url']?.toString() ?? '';
    var activo = actual?['activo'] != false;
    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, cambiar) => AlertDialog(
          title: Text(
            indice == null ? 'Nuevo banner publicitario' : 'Editar banner',
          ),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (url.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        url,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final foto = await _imagenes.pickImage();
                      if (foto == null) return;
                      final subida = await _imagenes.uploadImageToCloudinary(
                        foto,
                      );
                      if (subida != null) cambiar(() => url = subida);
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      url.isEmpty ? 'Subir imagen de oferta' : 'Cambiar imagen',
                    ),
                  ),
                  TextField(
                    controller: titulo,
                    maxLength: 70,
                    decoration: const InputDecoration(
                      labelText: 'Título de la oferta *',
                    ),
                  ),
                  TextField(
                    controller: descripcion,
                    maxLength: 180,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Descripción (opcional)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visible para clientes'),
                    value: activo,
                    onChanged: (v) => cambiar(() => activo = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: url.isEmpty || titulo.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (guardar != true || !mounted) return;
    final item = {
      'url': url,
      'titulo': titulo.text.trim(),
      'descripcion': descripcion.text.trim(),
      'activo': activo,
    };
    setState(() {
      if (indice == null) {
        _banners.add(item);
      } else {
        _banners[indice] = item;
      }
    });
    await _db.collection('configuracion_app').doc('principal').set({
      'fotos_informativas': _banners,
      'banners_actualizados_en': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Banners publicitarios')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _cargando ? null : () => _editar(),
      icon: const Icon(Icons.add),
      label: const Text('Nueva oferta'),
    ),
    body: _cargando
        ? const Center(child: CircularProgressIndicator())
        : _banners.isEmpty
        ? const Center(child: Text('Aún no hay banners publicitarios.'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _banners.length,
            itemBuilder: (_, i) {
              final b = _banners[i];
              return Card(
                child: ListTile(
                  leading: b['url']?.toString().isNotEmpty == true
                      ? Image.network(
                          b['url'],
                          width: 66,
                          height: 48,
                          fit: BoxFit.cover,
                        )
                      : const Icon(Icons.image),
                  title: Text(b['titulo'] ?? ''),
                  subtitle: Text(
                    b['activo'] == false
                        ? 'Oculto'
                        : (b['descripcion'] ?? 'Visible'),
                  ),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editar(actual: b, indice: i),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          setState(() => _banners.removeAt(i));
                          await _db
                              .collection('configuracion_app')
                              .doc('principal')
                              .set({
                                'fotos_informativas': _banners,
                              }, SetOptions(merge: true));
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
  );
}

import 'package:flutter/material.dart';
import '../../services/image_service.dart';

/// Editor de presentaciones comerciales vinculadas a los códigos alternos.
/// No altera unidades_alternas, que se utiliza para equivalencias de bultos.
class PresentacionesCatalogoEditor extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;
  final bool dark;
  final String nombreProducto;

  const PresentacionesCatalogoEditor({
    super.key,
    required this.items,
    required this.onChanged,
    required this.nombreProducto,
    this.dark = false,
  });

  @override
  State<PresentacionesCatalogoEditor> createState() =>
      _PresentacionesCatalogoEditorState();
}

class _PresentacionesCatalogoEditorState
    extends State<PresentacionesCatalogoEditor> {
  final _codigoCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _imageService = ImageService();
  late List<Map<String, dynamic>> _items;
  String _imageUrl = '';
  bool _subiendo = false;

  Color get _ink => widget.dark ? Colors.white : const Color(0xFF17322A);
  Color get _muted => widget.dark ? Colors.white60 : const Color(0xFF708078);
  Color get _border => widget.dark ? Colors.white12 : const Color(0xFFE2EAE4);

  @override
  void initState() {
    super.initState();
    _items = widget.items.map(Map<String, dynamic>.from).toList();
  }

  @override
  void didUpdateWidget(covariant PresentacionesCatalogoEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _items = widget.items.map(Map<String, dynamic>.from).toList();
    }
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _nombreCtrl.dispose();
    super.dispose();
  }

  Future<String?> _subirFoto(String actual) async {
    if (_subiendo) return null;
    final foto = await _imageService.pickImage();
    if (foto == null) return null;
    setState(() => _subiendo = true);
    try {
      final url = await _imageService.uploadImageToCloudinary(foto);
      if (url == null || url.isEmpty) {
        throw Exception('No se recibió la imagen.');
      }
      return url;
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  void _publicar() => widget.onChanged(
    _items.map((item) => Map<String, dynamic>.from(item)).toList(),
  );

  void _agregar() {
    final codigo = _codigoCtrl.text.trim();
    final nombre = _nombreCtrl.text.trim();
    if (codigo.isEmpty || nombre.isEmpty) return;
    if (_items.any((item) => item['codigo']?.toString() == codigo)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ese código alterno ya está agregado.')),
      );
      return;
    }
    setState(() {
      _items.add({
        'codigo': codigo,
        'nombre': nombre,
        'imageUrl': _imageUrl,
        'mostrar_en_catalogo': true,
      });
      _codigoCtrl.clear();
      _nombreCtrl.clear();
      _imageUrl = '';
    });
    _publicar();
  }

  Future<void> _editar(int index) async {
    final item = _items[index];
    final code = TextEditingController(text: item['codigo']?.toString() ?? '');
    final name = TextEditingController(text: item['nombre']?.toString() ?? '');
    var image = item['imageUrl']?.toString() ?? '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Editar presentación'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _preview(image, 112),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final url = await _subirFoto(image);
                    if (url != null) refresh(() => image = url);
                  },
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Cambiar foto de esta presentación'),
                ),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de presentación',
                  ),
                ),
                TextField(
                  controller: code,
                  decoration: const InputDecoration(
                    labelText: 'Código alterno',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (saved == true &&
        code.text.trim().isNotEmpty &&
        name.text.trim().isNotEmpty) {
      setState(() {
        _items[index] = {
          'codigo': code.text.trim(),
          'nombre': name.text.trim(),
          'imageUrl': image,
          'mostrar_en_catalogo': item['mostrar_en_catalogo'] != false,
        };
      });
      _publicar();
    }
    code.dispose();
    name.dispose();
  }

  Widget _preview(String url, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: widget.dark ? Colors.white10 : const Color(0xFFF2F6F2),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border),
    ),
    clipBehavior: Clip.antiAlias,
    child: url.isEmpty
        ? Icon(Icons.inventory_2_outlined, color: _muted, size: 32)
        : Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                Icon(Icons.broken_image_outlined, color: _muted),
          ),
  );

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: _muted, fontSize: 12),
    prefixIcon: Icon(icon, color: _muted, size: 18),
    filled: true,
    fillColor: widget.dark
        ? Colors.white.withValues(alpha: .04)
        : const Color(0xFFF7FAF7),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: _border),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Presentaciones y códigos alternos',
        style: TextStyle(
          color: _ink,
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        'Producto base: ${widget.nombreProducto}. Asigna un nombre y una foto a cada código; comparten precio e inventario del principal.',
        style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _codigoCtrl,
              style: TextStyle(color: _ink),
              decoration: _decoration('Código alterno', Icons.qr_code_rounded),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _nombreCtrl,
              style: TextStyle(color: _ink),
              decoration: _decoration(
                'Presentación (ej. Sobre)',
                Icons.sell_outlined,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          _preview(_imageUrl, 48),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: _subiendo
                ? null
                : () async {
                    final url = await _subirFoto(_imageUrl);
                    if (url != null && mounted) setState(() => _imageUrl = url);
                  },
            icon: _subiendo
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_camera_outlined, size: 17),
            label: Text(_imageUrl.isEmpty ? 'Agregar foto' : 'Cambiar foto'),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed:
                _codigoCtrl.text.trim().isEmpty ||
                    _nombreCtrl.text.trim().isEmpty
                ? null
                : _agregar,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Añadir'),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Expanded(
        child: _items.isEmpty
            ? Center(
                child: Text(
                  'Aún no hay presentaciones alternas.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              )
            : ListView.separated(
                itemCount: _items.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: _border),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    leading: _preview(item['imageUrl']?.toString() ?? '', 46),
                    title: Text(
                      item['nombre']?.toString() ?? '',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      'Código: ${item['codigo'] ?? ''} · ${item['mostrar_en_catalogo'] == false ? 'Oculta en el catálogo' : 'Visible en el catálogo'}',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                    onTap: () => _editar(index),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: item['mostrar_en_catalogo'] == false
                              ? 'Mostrar en catálogo del cliente'
                              : 'Ocultar del catálogo del cliente',
                          child: Switch.adaptive(
                            value: item['mostrar_en_catalogo'] != false,
                            onChanged: (visible) {
                              setState(() {
                                _items[index] = {
                                  ...item,
                                  'mostrar_en_catalogo': visible,
                                };
                              });
                              _publicar();
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: 'Quitar presentación',
                          onPressed: () {
                            setState(() => _items.removeAt(index));
                            _publicar();
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    ],
  );
}

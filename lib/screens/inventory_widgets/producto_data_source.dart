import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/image_service.dart';
import '../../services/product_service.dart';
import 'edit_product_dialog.dart';

class ProductoDataSource extends DataTableSource {
  List<QueryDocumentSnapshot> _productos;
  final BuildContext context;
  final ImageService _imageService = ImageService();
  final ProductService _productService = ProductService();
  final Future<void> Function()? onProductoEditado;

  ProductoDataSource(
    this._productos,
    this.context, {
    this.onProductoEditado,
  });

  void actualizarDatos(List<QueryDocumentSnapshot> nuevos) { _productos = nuevos; notifyListeners(); }

  // --- LÓGICA DE EDICIÓN IN-LINE (AL TOQUE) ---
  void _editarNombreRapido(String id, String nombreActual) {
    TextEditingController ctrl = TextEditingController(text: nombreActual);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Renombrar Producto', style: TextStyle(fontSize: 16)),
        content: TextField(controller: ctrl, decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () async {
              await FirebaseFirestore.instance.collection('productos').doc(id).update({'nombre': ctrl.text.trim()});
              if (context.mounted) Navigator.pop(context);
            }, 
            child: const Text('Guardar')
          ),
        ],
      ),
    );
  }

  Future<void> _cambiarFotoDirecto(String id) async {
    final imagen = await _imageService.pickImage();
    if (imagen != null) {
      String? link = await _imageService.uploadImageToCloudinary(imagen);
      if (link != null) {
        await FirebaseFirestore.instance.collection('productos').doc(id).update({'imageUrl': link});
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📸 Foto actualizada')));
      }
    }
  }

  void _confirmarEliminacion(String id, String nombre) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(children: [Icon(Icons.warning, color: Colors.red), SizedBox(width: 8), Text('¿Eliminar?')]),
        content: Text('Se borrará "$nombre" para siempre.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await _productService.deleteProduct(id);
              if (context.mounted) Navigator.pop(context);
            }, child: const Text('Eliminar')
          )
        ],
      ),
    );
  }

  @override
  DataRow? getRow(int index) {
    if (index >= _productos.length) return null;
    final doc = _productos[index];
    final data = doc.data() as Map<String, dynamic>;
    final String imageUrl = data['imageUrl'] ?? '';
    final bool activo = data['enExistencia'] ?? true;
    final int extras = (data['unidades_alternas'] as List? ?? []).length;

    return DataRow(cells: [
      // 1. FOTO EDITABLE
      DataCell(
        Tooltip(
          message: 'Toca para cambiar foto',
          child: InkWell(
            onTap: () => _cambiarFotoDirecto(doc.id),
            child: Container(
              width: 45, height: 45,
              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey[300]!)),
              clipBehavior: Clip.hardEdge,
              child: imageUrl.isNotEmpty ? Image.network(imageUrl, fit: BoxFit.cover) : const Icon(Icons.add_a_photo, size: 20, color: Colors.blueGrey),
            ),
          ),
        )
      ),
      
      // 2. CÓDIGO Y NOMBRE EDITABLE
      DataCell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(doc.id, style: const TextStyle(fontSize: 10, color: Colors.grey, letterSpacing: 1)),
            Tooltip(
              message: 'Toca para editar nombre',
              child: InkWell(
                onTap: () => _editarNombreRapido(doc.id, data['nombre'] ?? ''),
                child: Text(data['nombre'] ?? 'Sin nombre', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: Colors.teal)),
              ),
            ),
          ],
        )
      ),
      
      // 3. PRECIO
      DataCell(Text('Bs. ${(data['precio'] ?? 0).toStringAsFixed(2)}', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.w900))),
      
      // 4. PRESENTACIONES (Unidad Base + Bultos)
      DataCell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(data['unidad'] ?? 'Und', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            if (extras > 0) Text('+$extras Presentaciones', style: const TextStyle(fontSize: 10, color: Colors.teal, fontWeight: FontWeight.bold))
            else const Text('Solo al detal', style: TextStyle(fontSize: 10, color: Colors.grey))
          ],
        )
      ),

      // 5. ESTADO (SWITCH DIRECTO)
      DataCell(
        Switch(
          value: activo,
          activeThumbColor: Colors.green,
          onChanged: (val) => FirebaseFirestore.instance.collection('productos').doc(doc.id).update({'enExistencia': val}),
        )
      ),

      // 6. ACCIONES (DIÁLOGO PROFUNDO)
      DataCell(
        Row(
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[50], foregroundColor: Colors.blueGrey[900], elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 10)),
              icon: const Icon(Icons.settings, size: 16),
              label: const Text('Detalles'),
              onPressed: () async {
                final guardo = await showDialog<bool>(
                  context: context,
                  builder: (c) => EditProductDialog(docId: doc.id, currentData: data),
                );
                if (guardo == true) {
                  await onProductoEditado?.call();
                }
              },
            ),
            const SizedBox(width: 5),
            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _confirmarEliminacion(doc.id, data['nombre'] ?? '')),
          ],
        )
      ),
    ]);
  }

  @override bool get isRowCountApproximate => false;
  @override int get rowCount => _productos.length;
  @override int get selectedRowCount => 0;
}
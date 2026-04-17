// lib/screens/app_config_widgets/fotos_config_widget.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/image_service.dart';
import 'admin_card_wrapper.dart';

class FotosConfigWidget extends StatefulWidget {
  const FotosConfigWidget({super.key});

  @override
  State<FotosConfigWidget> createState() => _FotosConfigWidgetState();
}

class _FotosConfigWidgetState extends State<FotosConfigWidget> {
  final ImageService _imageService = ImageService(); 
  
  final TextEditingController _tituloCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();
  
  String _tipoSeleccionado = 'imagen'; 
  String _colorSeleccionado = '0xFF2E7D32'; 
  XFile? _imagenSeleccionada;
  bool _estaSubiendo = false;

  final Map<String, String> _paletaColores = {
    'Verde Bojo': '0xFF2E7D32',
    'Naranja Bojo': '0xFFEF6C00',
    'Azul Corporativo': '0xFF1565C0',
    'Rojo Alerta': '0xFFC62828',
    'Morado Oferta': '0xFF6A1B9A',
    'Gris Oscuro': '0xFF37474F',
  };

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFoto() async {
    final imagen = await _imageService.pickImage();
    if (imagen != null) setState(() => _imagenSeleccionada = imagen);
  }

  Future<void> _subirYNuevaFoto() async {
    if (_tipoSeleccionado == 'imagen' && _imagenSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Selecciona una foto para tu Flyer'), backgroundColor: Colors.orange));
      return;
    }
    if (_tituloCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ Escribe un título para el anuncio'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _estaSubiendo = true);

    try {
      String linkFoto = '';
      if (_tipoSeleccionado == 'imagen' && _imagenSeleccionada != null) {
        String? subida = await _imageService.uploadImageToCloudinary(_imagenSeleccionada!);
        if (subida == null) throw 'Error al subir a Cloudinary';
        linkFoto = subida;
      }

      Map<String, dynamic> nuevoAnuncio = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'tipo': _tipoSeleccionado,
        'titulo': _tituloCtrl.text.trim(),
        'descripcion': _descCtrl.text.trim(),
        'urlDestino': _urlCtrl.text.trim(),
        'imageUrl': linkFoto,
        'colorFondo': _colorSeleccionado,
      };

      await FirebaseFirestore.instance.collection('configuracion_app').doc('principal').set({
        'fotos_informativas': FieldValue.arrayUnion([nuevoAnuncio])
      }, SetOptions(merge: true));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Anuncio publicado con éxito'), backgroundColor: Colors.teal));
        setState(() {
          _imagenSeleccionada = null;
          _tituloCtrl.clear();
          _descCtrl.clear();
          _urlCtrl.clear();
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _estaSubiendo = false);
    }
  }

  Future<void> _eliminarAnuncio(Map<String, dynamic> foto) async {
    await FirebaseFirestore.instance.collection('configuracion_app').doc('principal').update({
      'fotos_informativas': FieldValue.arrayRemove([foto])
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return AdminCardWrapper(
      titulo: 'Cartelera y Anuncios Interactivos',
      icono: Icons.photo_library_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Crea flyers con imágenes o banners de texto. Puedes agregarles links para que el cliente vaya a WhatsApp, Instagram o páginas web al tocarlos.', style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(height: 25),

          // Contenedor responsivo
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[200]!)),
            child: isMobile 
              ? Column(children: _buildFormulario(isMobile)) // Apilado en celular
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: _buildFormulario(isMobile)), // Lado a lado en PC
          ),

          const SizedBox(height: 40),
          Text('Cartelera Actual en Vivo', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
          const SizedBox(height: 15),

          // GALERÍA
          SizedBox(
            height: 190,
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('configuracion_app').doc('principal').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || !snapshot.data!.exists) return const Center(child: Text('Aún no hay anuncios subidos.', style: TextStyle(color: Colors.grey)));

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final List<dynamic> fotos = data['fotos_informativas'] ?? [];

                if (fotos.isEmpty) return const Center(child: Text('No hay anuncios activos en la cartelera.', style: TextStyle(color: Colors.grey)));

                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: fotos.length,
                  separatorBuilder: (c, i) => const SizedBox(width: 15),
                  itemBuilder: (context, index) => _crearTarjetaFotoGaleria(fotos[index] as Map<String, dynamic>),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  List<Widget> _buildFormulario(bool isMobile) {
    return [
      Expanded(
        flex: isMobile ? 0 : 1, // En celular no usa Expanded para no romper
        child: Column(
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'imagen', label: Text('Flyer'), icon: Icon(Icons.image)),
                ButtonSegment(value: 'texto', label: Text('Texto'), icon: Icon(Icons.text_fields)),
              ],
              selected: {_tipoSeleccionado},
              onSelectionChanged: (Set<String> newSelection) => setState(() => _tipoSeleccionado = newSelection.first),
            ),
            const SizedBox(height: 20),
            
            if (_tipoSeleccionado == 'imagen')
              GestureDetector(
                onTap: _estaSubiendo ? null : _seleccionarFoto,
                child: Container(
                  width: 140, height: 140,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.teal[200]!)),
                  child: _imagenSeleccionada != null
                      ? const Icon(Icons.image_search, color: Colors.teal, size: 40)
                      : const Icon(Icons.add_a_photo, color: Colors.grey, size: 40),
                ),
              ),

            if (_tipoSeleccionado == 'texto')
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Color de Fondo:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _colorSeleccionado,
                    decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true, fillColor: Colors.white, filled: true),
                    items: _paletaColores.entries.map((e) => DropdownMenuItem(value: e.value, child: Row(children: [Container(width: 15, height: 15, decoration: BoxDecoration(color: Color(int.parse(e.value)), shape: BoxShape.circle)), const SizedBox(width: 10), Text(e.key, style: const TextStyle(fontSize: 12))]))).toList(),
                    onChanged: (val) => setState(() => _colorSeleccionado = val!),
                  ),
                ],
              ),
              if(isMobile) const SizedBox(height: 20),
          ],
        ),
      ),
      if (!isMobile) const SizedBox(width: 30),
      Expanded(
        flex: isMobile ? 0 : 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInput(_tituloCtrl, 'Título Principal (Corto y llamativo)'),
            const SizedBox(height: 15),
            if (_tipoSeleccionado == 'texto') ...[
              _buildInput(_descCtrl, 'Descripción / Subtítulo', maxLines: 2),
              const SizedBox(height: 15),
            ],
            _buildInput(_urlCtrl, 'Link Interactivo (Ej: https://wa.me...)', icon: Icons.link),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _estaSubiendo ? null : _subirYNuevaFoto,
                icon: _estaSubiendo ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded),
                label: Text(_estaSubiendo ? 'Publicando...' : 'Publicar Anuncio', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      )
    ];
  }

  Widget _buildInput(TextEditingController ctrl, String hint, {int maxLines = 1, IconData? icon}) {
    return TextField(
      controller: ctrl, maxLines: maxLines,
      style: GoogleFonts.inter(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint, prefixIcon: icon != null ? Icon(icon, color: Colors.grey) : null,
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _crearTarjetaFotoGaleria(Map<String, dynamic> foto) {
    bool esTexto = foto['tipo'] == 'texto';
    bool tieneLink = foto['urlDestino'] != null && foto['urlDestino'].toString().isNotEmpty;
    Color colorFondo = Color(int.parse(foto['colorFondo'] ?? '0xFF2E7D32'));

    return Container(
      width: 220,
      decoration: BoxDecoration(color: esTexto ? colorFondo : Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!esTexto) Image.network(foto['imageUrl'] ?? '', fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image, color: Colors.grey)),
                if (esTexto)
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(foto['titulo'] ?? '', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 5),
                        Text(foto['descripcion'] ?? '', style: GoogleFonts.inter(color: Colors.white70, fontSize: 11), maxLines: 3, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                Positioned(
                  top: 8, right: 8,
                  child: InkWell(
                    onTap: () => _eliminarAnuncio(foto),
                    child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.9), shape: BoxShape.circle), child: const Icon(Icons.delete_outline, color: Colors.white, size: 16)),
                  ),
                )
              ],
            ),
          ),
          Container(
            color: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(esTexto ? Icons.text_fields : Icons.image, size: 14, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(child: Text(foto['titulo'] ?? 'Sin título', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 11, color: const Color(0xFF1F2937)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (tieneLink) const Icon(Icons.link, size: 14, color: Colors.teal),
              ],
            ),
          )
        ],
      ),
    );
  }
}
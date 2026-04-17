// lib/screens/app_config_widgets/tema_config_widget.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_config_service.dart';
import 'admin_card_wrapper.dart';

class TemaConfigWidget extends StatefulWidget {
  const TemaConfigWidget({super.key});

  @override
  State<TemaConfigWidget> createState() => _TemaConfigWidgetState();
}

class _TemaConfigWidgetState extends State<TemaConfigWidget> {
  final AppConfigService _configService = AppConfigService();
  final TextEditingController _nombreCtrl = TextEditingController();

  Color _colorPrimario = const Color(0xFF2E7D32); 
  Color _colorSecundario = const Color(0xFFEF6C00); 
  final String _fondoUrl = 'https://images.unsplash.com/photo-1698230653391-85ffb85f94c3?q=80&w=387&auto=format&fit=crop';
  
  XFile? _nuevoFondoSeleccionado;
  bool _estaGuardando = false;

  final List<Color> _paletaColores = [
    const Color(0xFF2E7D32), const Color(0xFF10B981), const Color(0xFF1565C0),
    const Color(0xFF6366F1), const Color(0xFF8B5CF6), const Color(0xFFF59E0B),
    const Color(0xFFEF4444), const Color(0xFF1F2937),
  ];

  @override
  Widget build(BuildContext context) {
    // Detectar si la pantalla es ancha (PC/Tablet grande) o pequeña (Celular)
    final bool isDesktop = MediaQuery.of(context).size.width >= 850;

    // Los controles de la izquierda
    Widget controles = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Identidad de la Temporada", "Nombre interno del tema actual"),
        _buildInputText(_nombreCtrl, 'Ej: Cosecha Sanare 2026'),
        const SizedBox(height: 30),
        
        // Colores: Si es celular, apilar. Si es PC, lado a lado.
        isDesktop ? Row(
          children: [
            Expanded(child: _buildSelectorSeccion("Color Primario", "Botones y Barras", true)),
            const SizedBox(width: 20),
            Expanded(child: _buildSelectorSeccion("Color Secundario", "Acentos y Ofertas", false)),
          ],
        ) : Column(
          children: [
            _buildSelectorSeccion("Color Primario", "Botones y Barras", true),
            const SizedBox(height: 20),
            _buildSelectorSeccion("Color Secundario", "Acentos y Ofertas", false),
          ],
        ),
        
        const SizedBox(height: 30),
        _buildLabel("Imagen de Fondo Principal", "Se aplicará detrás de las tarjetas de productos"),
        const SizedBox(height: 15),
        _buildBotonSubirFondo(),
        const SizedBox(height: 40),
        _buildBotonGuardar(),
      ],
    );

    return AdminCardWrapper(
      titulo: 'Personalización Estética (Tema)',
      icono: Icons.palette_rounded,
      // Lógica Responsiva: Fila en PC, Columna en Celular
      child: isDesktop 
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: controles),
              const SizedBox(width: 50),
              Expanded(flex: 2, child: _buildMockupContainer()),
            ],
          )
        : Column(
            children: [
              _buildMockupContainer(), // Mostramos el teléfono arriba en celular
              const SizedBox(height: 40),
              const Divider(),
              const SizedBox(height: 30),
              controles,
            ],
          ),
    );
  }

  // --- WIDGETS DE CONTROL ---
  Widget _buildSelectorSeccion(String titulo, String sub, bool primario) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(titulo, sub),
        const SizedBox(height: 10),
        _buildSelectorColores(primario),
      ],
    );
  }

  Widget _buildLabel(String titulo, String subtitulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF374151))),
          Text(subtitulo, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _buildInputText(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      onChanged: (v) => setState(() {}),
      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint, filled: true, fillColor: const Color(0xFFF3F4F6),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }

  Widget _buildSelectorColores(bool esPrimario) {
    return Wrap(
      spacing: 8, runSpacing: 8,
      children: _paletaColores.map((color) {
        final bool seleccionado = esPrimario ? _colorPrimario == color : _colorSecundario == color;
        return GestureDetector(
          onTap: () => setState(() => esPrimario ? _colorPrimario = color : _colorSecundario = color),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: color, shape: BoxShape.circle,
              border: seleccionado ? Border.all(color: Colors.white, width: 3) : null,
              boxShadow: seleccionado ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 8, offset: const Offset(0, 4))] : null,
            ),
            child: seleccionado ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBotonSubirFondo() {
    return InkWell(
      onTap: () async {
        final XFile? img = await ImagePicker().pickImage(source: ImageSource.gallery);
        if (img != null) setState(() => _nuevoFondoSeleccionado = img);
      },
      child: Container(
        height: 100,
        decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[300]!)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_rounded, color: _colorPrimario, size: 28),
            const SizedBox(width: 15),
            Text(_nuevoFondoSeleccionado == null ? "Cambiar imagen de fondo" : "¡Imagen lista!", style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }

  Widget _buildBotonGuardar() {
    return SizedBox(
      width: double.infinity, height: 60,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _colorPrimario, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 8, shadowColor: _colorPrimario.withValues(alpha: 0.4),
        ),
        onPressed: _estaGuardando ? null : () async {
          setState(() => _estaGuardando = true);
          await _configService.saveTemaApp(_nombreCtrl.text, _colorPrimario.toARGB32(), _colorSecundario.toARGB32(), _fondoUrl);
          if (mounted) setState(() => _estaGuardando = false);
        },
        child: _estaGuardando ? const CircularProgressIndicator(color: Colors.white) : Text('ACTUALIZAR APARIENCIA', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, letterSpacing: 1)),
      ),
    );
  }

  Widget _buildMockupContainer() {
    return Column(
      children: [
        Text("VISTA PREVIA", style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.grey[400], letterSpacing: 2)),
        const SizedBox(height: 20),
        Container(
          width: 250, height: 500, padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(45), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 40, offset: const Offset(0, 20))]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(35),
            child: Stack(
              children: [
                Positioned.fill(child: Image.network(_fondoUrl, fit: BoxFit.cover)),
                Container(color: Colors.black.withValues(alpha: 0.3)),
                Column(
                  children: [
                    Container(
                      height: 70, padding: const EdgeInsets.only(top: 25, left: 15, right: 15), color: _colorPrimario,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Icon(Icons.menu, color: Colors.white, size: 18),
                          Text(_nombreCtrl.text.isEmpty ? "Mi Bojo" : _nombreCtrl.text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          Stack(alignment: Alignment.center, children: [const Icon(Icons.shopping_cart, color: Colors.white, size: 18), Positioned(top: 0, right: 0, child: CircleAvatar(radius: 4, backgroundColor: _colorSecundario))]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildMiniProduct(),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(color: _colorPrimario, borderRadius: BorderRadius.circular(25), boxShadow: [BoxShadow(color: _colorSecundario.withValues(alpha: 0.5), blurRadius: 10)]),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.qr_code_scanner, color: Colors.white, size: 18), SizedBox(width: 8), Text("ESCANEAR", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10))]),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniProduct() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15), padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(height: 8, width: 80, color: Colors.grey[300]), const SizedBox(height: 4), Text("Bs. 45.00", style: TextStyle(color: _colorSecundario, fontWeight: FontWeight.bold, fontSize: 10))])),
          Icon(Icons.add_circle, color: _colorPrimario, size: 20),
        ],
      ),
    );
  }
}
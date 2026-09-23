import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_card_wrapper.dart';

class TemaConfigSimplified extends StatefulWidget {
  const TemaConfigSimplified({super.key});

  @override
  State<TemaConfigSimplified> createState() => _TemaConfigSimplifiedState();
}

class _TemaConfigSimplifiedState extends State<TemaConfigSimplified> {
  int _colorPrimario = 0xFF2E7D32;
  int _colorSecundario = 0xFFEF6C00;
  bool _modoOscuro = false;
  String _fuente = 'dmSans';
  double _radioBordes = 16;
  bool _cargando = true;
  bool _guardando = false;

  static const List<Map<String, dynamic>> _colores = [
    {'nombre': 'Verde', 'color': 0xFF2E7D32},
    {'nombre': 'Naranja', 'color': 0xFFEF6C00},
    {'nombre': 'Azul', 'color': 0xFF1565C0},
    {'nombre': 'Morado', 'color': 0xFF7A6AC6},
    {'nombre': 'Rojo', 'color': 0xFFD32F2F},
    {'nombre': 'Teal', 'color': 0xFF00897B},
    {'nombre': 'Indigo', 'color': 0xFF3949AB},
    {'nombre': 'Pink', 'color': 0xFFC2185B},
  ];

  static const List<Map<String, String>> _fuentes = [
    {'nombre': 'DM Sans', 'value': 'dmSans'},
    {'nombre': 'Philosopher', 'value': 'philosopher'},
    {'nombre': 'Poppins', 'value': 'poppins'},
    {'nombre': 'Inter', 'value': 'inter'},
    {'nombre': 'Roboto', 'value': 'roboto'},
  ];

  @override
  void initState() {
    super.initState();
    _cargarTema();
  }

  Future<void> _cargarTema() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('principal')
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        final tema = data['tema'] ?? {};
        setState(() {
          _colorPrimario = tema['color_primario'] ?? 0xFF2E7D32;
          _colorSecundario = tema['color_secundario'] ?? 0xFFEF6C00;
          _modoOscuro = tema['modo_oscuro'] ?? false;
          _fuente = tema['fuente'] ?? 'dmSans';
          _radioBordes = (tema['radio_bordes'] ?? 16).toDouble();
          _cargando = false;
        });
      } else {
        setState(() => _cargando = false);
      }
    } catch (e) {
      setState(() => _cargando = false);
    }
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('principal')
          .set({
        'tema': {
          'color_primario': _colorPrimario,
          'color_secundario': _colorSecundario,
          'modo_oscuro': _modoOscuro,
          'fuente': _fuente,
          'radio_bordes': _radioBordes,
          'fecha_actualizacion': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Tema actualizado'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(4),
      child: AdminCardWrapper(
        titulo: 'Tema de la App',
        icono: Icons.palette_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Define los colores y estilo visual que verá el cliente.',
              style: GoogleFonts.dmSans(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),

            // ── COLOR PRIMARIO ──
            _sectionTitle('Color Primario'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _colores.map((c) {
                final selected = _colorPrimario == c['color'];
                return GestureDetector(
                  onTap: () => setState(() => _colorPrimario = c['color']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(c['color'] as int),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? const Color(0xFF1F2937) : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: selected
                          ? [BoxShadow(color: Color(c['color'] as int).withValues(alpha: 0.4), blurRadius: 8)]
                          : null,
                    ),
                    child: selected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // ── COLOR SECUNDARIO ──
            _sectionTitle('Color Secundario'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _colores.map((c) {
                final selected = _colorSecundario == c['color'];
                return GestureDetector(
                  onTap: () => setState(() => _colorSecundario = c['color']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(c['color'] as int),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? const Color(0xFF1F2937) : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: selected
                          ? [BoxShadow(color: Color(c['color'] as int).withValues(alpha: 0.4), blurRadius: 8)]
                          : null,
                    ),
                    child: selected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            // ── MODO OSCURO ──
            _sectionTitle('Modo Oscuro'),
            const SizedBox(height: 10),
            SwitchListTile(
              value: _modoOscuro,
              onChanged: (v) => setState(() => _modoOscuro = v),
              title: Text('Activar modo oscuro', style: GoogleFonts.dmSans(fontSize: 14)),
              subtitle: Text('El cliente podrá alternar entre claro y oscuro', style: GoogleFonts.dmSans(fontSize: 12, color: Colors.grey)),
              activeColor: Color(_colorPrimario),
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: 24),

            // ── FUENTE ──
            _sectionTitle('Tipografía'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _fuentes.map((f) {
                final selected = _fuente == f['value'];
                return ChoiceChip(
                  label: Text(f['nombre']!, style: GoogleFonts.dmSans(fontSize: 12)),
                  selected: selected,
                  selectedColor: Color(_colorPrimario).withValues(alpha: 0.15),
                  onSelected: (_) => setState(() => _fuente = f['value']!),
                  side: BorderSide(
                    color: selected ? Color(_colorPrimario) : Colors.grey.shade300,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // ── RADIO DE BORDES ──
            _sectionTitle('Radio de Bordes: ${_radioBordes.round()}px'),
            const SizedBox(height: 10),
            Slider(
              value: _radioBordes,
              min: 0,
              max: 50,
              divisions: 50,
              activeColor: Color(_colorPrimario),
              onChanged: (v) => setState(() => _radioBordes = v),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cuadrado', style: GoogleFonts.dmSans(fontSize: 11, color: Colors.grey)),
                Text('Redondo', style: GoogleFonts.dmSans(fontSize: 11, color: Colors.grey)),
              ],
            ),

            const SizedBox(height: 28),

            // ── PREVIEW ──
            _sectionTitle('Vista Previa'),
            const SizedBox(height: 12),
            _buildPreview(),

            const SizedBox(height: 28),

            // ── GUARDAR ──
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(_colorPrimario),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(_guardando ? 'Guardando...' : 'Guardar Tema'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(text, style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14, color: const Color(0xFF374151)));
  }

  Widget _buildPreview() {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _modoOscuro ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(_radioBordes),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: Color(_colorPrimario), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.eco_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Text('MIBOJO', style: GoogleFonts.philosopher(color: _modoOscuro ? Colors.white : const Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Color(_colorPrimario), Color(_colorPrimario).withValues(alpha: 0.7)]),
              borderRadius: BorderRadius.circular(_radioBordes / 2),
            ),
            child: Center(
              child: Text('Hero Banner', style: GoogleFonts.dmSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
          const SizedBox(height: 12),
          Text('Lo más pedido', style: GoogleFonts.philosopher(color: _modoOscuro ? Colors.white : const Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniCard('Producto', 0xFFEF6C00),
              const SizedBox(width: 8),
              _miniCard('Producto', _colorPrimario),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(_colorSecundario),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radioBordes / 3)),
              ),
              onPressed: () {},
              child: Text('Acción', style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniCard(String label, int color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _modoOscuro ? const Color(0xFF1E293B) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(_radioBordes / 3),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Color(color).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.eco_rounded, color: Color(color), size: 18),
            ),
            const SizedBox(height: 6),
            Text(label, style: GoogleFonts.dmSans(fontSize: 9, color: _modoOscuro ? Colors.white70 : Colors.grey)),
          ],
        ),
      ),
    );
  }
}

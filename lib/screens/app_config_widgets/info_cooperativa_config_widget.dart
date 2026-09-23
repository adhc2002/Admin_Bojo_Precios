import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_card_wrapper.dart';

class InfoCooperativaWidget extends StatefulWidget {
  const InfoCooperativaWidget({super.key});

  @override
  State<InfoCooperativaWidget> createState() => _InfoCooperativaWidgetState();
}

class _InfoCooperativaWidgetState extends State<InfoCooperativaWidget> {
  final _nombreCtrl = TextEditingController();
  final _misionCtrl = TextEditingController();
  final _visionCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  bool _cargando = true;
  bool _guardando = false;

  static const _defaults = {
    'nombre': 'Mi Bojó',
    'mision': 'Somos una cooperativa de ahorro y crédito dedicada al apoyo de productores y emprendedores de la región.',
    'vision': 'Ser la principal opción de ahorro, crédito y servicios para nuestros asociados.',
    'direccion': 'Sanare, Lara',
    'telefono': '+58 424-1234567',
  };

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _misionCtrl.dispose();
    _visionCtrl.dispose();
    _direccionCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('principal')
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        final info = data['info_cooperativa'];
        if (info != null && info is Map && info.isNotEmpty) {
          setState(() {
            _nombreCtrl.text = info['nombre'] ?? _defaults['nombre']!;
            _misionCtrl.text = info['mision'] ?? _defaults['mision']!;
            _visionCtrl.text = info['vision'] ?? _defaults['vision']!;
            _direccionCtrl.text = info['direccion'] ?? _defaults['direccion']!;
            _telefonoCtrl.text = info['telefono'] ?? _defaults['telefono']!;
            _cargando = false;
          });
          return;
        }
      }
      // Sin datos en Firebase: llenar con defaults
      _nombreCtrl.text = _defaults['nombre']!;
      _misionCtrl.text = _defaults['mision']!;
      _visionCtrl.text = _defaults['vision']!;
      _direccionCtrl.text = _defaults['direccion']!;
      _telefonoCtrl.text = _defaults['telefono']!;
    } catch (e) {
      _nombreCtrl.text = _defaults['nombre']!;
      _misionCtrl.text = _defaults['mision']!;
    }
    setState(() => _cargando = false);
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      await FirebaseFirestore.instance
          .collection('configuracion_app')
          .doc('principal')
          .set({
        'info_cooperativa': {
          'nombre': _nombreCtrl.text.trim(),
          'mision': _misionCtrl.text.trim(),
          'vision': _visionCtrl.text.trim(),
          'direccion': _direccionCtrl.text.trim(),
          'telefono': _telefonoCtrl.text.trim(),
        },
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Información actualizada'), backgroundColor: Color(0xFF10B981)),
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

    return AdminCardWrapper(
      titulo: 'Información de la Cooperativa',
      icono: Icons.business_rounded,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Datos que aparecen en el footer "MiBojo" de la app del cliente.',
              style: GoogleFonts.dmSans(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),
            _buildField(controller: _nombreCtrl, label: 'Nombre', icon: Icons.store_rounded, hint: 'Ej: Mi Bojó'),
            const SizedBox(height: 16),
            _buildField(controller: _misionCtrl, label: 'Misión', icon: Icons.flag_rounded, hint: 'Somos una cooperativa...', maxLines: 3),
            const SizedBox(height: 16),
            _buildField(controller: _visionCtrl, label: 'Visión', icon: Icons.visibility_rounded, hint: 'Ser la principal opción...', maxLines: 3),
            const SizedBox(height: 16),
            _buildField(controller: _direccionCtrl, label: 'Dirección', icon: Icons.location_on_outlined, hint: 'Sanare, Lara'),
            const SizedBox(height: 16),
            _buildField(controller: _telefonoCtrl, label: 'Teléfono', icon: Icons.phone_outlined, hint: '+58 424-1234567'),
            const SizedBox(height: 28),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(_guardando ? 'Guardando...' : 'Guardar'),
              ),
            ),
          ],
        ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF10B981)),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFF374151))),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.dmSans(fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.dmSans(color: Colors.grey.shade400, fontSize: 13),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF10B981), width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}

// lib/screens/app_config_widgets/mensaje_config_widget.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bojo_admin/services/app_config_service.dart';
import 'admin_card_wrapper.dart'; // Importamos el envoltorio mágico

class MensajeConfigWidget extends StatefulWidget {
  const MensajeConfigWidget({super.key});

  @override
  State<MensajeConfigWidget> createState() => _MensajeConfigWidgetState();
}

class _MensajeConfigWidgetState extends State<MensajeConfigWidget> {
  final TextEditingController _mensajeCtrl = TextEditingController();
  final AppConfigService _configService = AppConfigService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cargarMensaje();
  }

  Future<void> _cargarMensaje() async {
    String? msg = await _configService.getMensajeBienvenida();
    if (msg != null && mounted) {
      setState(() => _mensajeCtrl.text = msg);
    }
  }

  Future<void> _guardarMensaje() async {
    setState(() => _isLoading = true);
    await _configService.updateMensajeBienvenida(_mensajeCtrl.text);
    setState(() => _isLoading = false);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('¡Mensaje de bienvenida actualizado!'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminCardWrapper(
      titulo: 'Mensaje de Bienvenida',
      icono: Icons.waving_hand_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Este texto aparecerá en la pantalla principal de los clientes de Sanare.",
            style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _mensajeCtrl,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Ej: ¡Bienvenidos a Mi Bojo! Hoy tenemos hortalizas frescas...',
              filled: true,
              fillColor: Colors.grey[100], // Fondo gris moderno
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none, // Sin borde negro
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
              ),
            ),
          ),
          const SizedBox(height: 25),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 45,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                ),
                onPressed: _isLoading ? null : _guardarMensaje,
                icon: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save_rounded, size: 18),
                label: Text('Guardar Mensaje', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
    );
  }
}
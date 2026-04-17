// lib/screens/app_config_widgets/contacto_config_widget.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bojo_admin/services/app_config_service.dart';
import 'admin_card_wrapper.dart';

class ContactoConfigWidget extends StatefulWidget {
  const ContactoConfigWidget({super.key});

  @override
  State<ContactoConfigWidget> createState() => _ContactoConfigWidgetState();
}

class _ContactoConfigWidgetState extends State<ContactoConfigWidget> {
  final TextEditingController _whatsappCtrl = TextEditingController();
  final AppConfigService _configService = AppConfigService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _cargarContacto();
  }

  Future<void> _cargarContacto() async {
    String? ws = await _configService.getWhatsappContacto();
    if (ws != null && mounted) {
      setState(() => _whatsappCtrl.text = ws);
    }
  }

  Future<void> _guardarContacto() async {
    setState(() => _isLoading = true);
    await _configService.updateWhatsappContacto(_whatsappCtrl.text);
    setState(() => _isLoading = false);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('¡Número de WhatsApp actualizado!'),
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
      titulo: 'Atención al Cliente',
      icono: Icons.support_agent_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Número de WhatsApp donde los clientes de la cooperativa enviarán sus dudas.",
            style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _whatsappCtrl,
            keyboardType: TextInputType.phone,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.phone_android_rounded, color: Colors.grey),
              hintText: 'Ej: +584121234567',
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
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
                onPressed: _isLoading ? null : _guardarContacto,
                icon: _isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.save_rounded, size: 18),
                label: Text('Guardar Número', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
    );
  }
}
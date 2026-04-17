// lib/screens/app_config_widgets/admin_card_wrapper.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminCardWrapper extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final Widget child;

  const AdminCardWrapper({
    super.key,
    required this.titulo,
    required this.icono,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Detectamos si es celular (ancho menor a 600px)
    final bool isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 35), // Menos padding en celular
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 16 : 24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 8 : 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12)
                ),
                child: Icon(icono, color: const Color(0xFF10B981), size: isMobile ? 20 : 24),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  titulo, 
                  style: GoogleFonts.poppins(fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFF3F4F6), thickness: 1.5),
          const SizedBox(height: 25),
          child, 
        ],
      ),
    );
  }
}
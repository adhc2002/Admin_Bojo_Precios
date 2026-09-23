import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/app_config_service.dart';
import 'admin_card_wrapper.dart';

class ContactoConfigWidget extends StatefulWidget {
  const ContactoConfigWidget({super.key});

  @override
  State<ContactoConfigWidget> createState() => _ContactoConfigWidgetState();
}

class _ContactoConfigWidgetState extends State<ContactoConfigWidget> {
  final AppConfigService _configService = AppConfigService();
  bool _estaGuardando = false;

  List<Map<String, dynamic>> _numeros = [];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final doc = await _configService.getConfigData();
    if (doc.exists && doc.data() != null) {
      final data = doc.data() as Map<String, dynamic>;
      
      setState(() {
        if (data.containsKey('numeros_whatsapp')) {
          _numeros = List<Map<String, dynamic>>.from(data['numeros_whatsapp']);
        } else if (data.containsKey('whatsapp') && data['whatsapp'].toString().isNotEmpty) {
          _numeros = [{'nombre': 'Soporte Principal', 'numero': data['whatsapp']}];
        }
      });
    }
  }

  Future<void> _guardar() async {
    setState(() => _estaGuardando = true);
    try {
      await _configService.saveNumerosWhatsapp(_numeros);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Contactos actualizados'), backgroundColor: Color(0xFF10B981)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _estaGuardando = false);
    }
  }

  // --- DIÁLOGO PARA AÑADIR NÚMERO ---
  void _mostrarDialogoNuevoNumero() {
    final TextEditingController nombreCtrl = TextEditingController();
    final TextEditingController numeroCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF10B981)),
            const SizedBox(width: 10),
            Text('Nuevo Contacto', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombreCtrl, 
              style: GoogleFonts.inter(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ej: Ventas / Reclamos', 
                labelText: 'Departamento o Nombre', 
                filled: true, fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
              )
            ),
            const SizedBox(height: 15),
            TextField(
              controller: numeroCtrl, 
              keyboardType: TextInputType.phone, 
              style: GoogleFonts.inter(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Ej: 584141234567', 
                labelText: 'Número (Código país sin +)', 
                filled: true, fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
              )
            ),
            const SizedBox(height: 15),
            Text('Importante: Escribe el número completo con el código 58 al principio, sin espacios ni símbolos.', style: GoogleFonts.inter(fontSize: 11, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text('Cancelar', style: GoogleFonts.inter(color: Colors.grey, fontWeight: FontWeight.bold))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              if (nombreCtrl.text.isNotEmpty && numeroCtrl.text.isNotEmpty) {
                setState(() => _numeros.add({'nombre': nombreCtrl.text.trim(), 'numero': numeroCtrl.text.trim()}));
                Navigator.pop(context);
              }
            },
            child: Text('Añadir', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminCardWrapper(
      titulo: 'Atención al Cliente (WhatsApp)',
      icono: Icons.support_agent_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                "Registra los números donde los clientes enviarán sus pedidos y dudas.",
                style: GoogleFonts.inter(color: Colors.grey[600], fontSize: 13),
              ),
              OutlinedButton.icon(
                onPressed: _mostrarDialogoNuevoNumero,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text('Añadir', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF10B981),
                  side: const BorderSide(color: Color(0xFF10B981)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          
          // --- LISTA DE NÚMEROS REGISTRADOS ---
          if (_numeros.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text("No hay números registrados aún.", style: GoogleFonts.inter(color: Colors.grey)),
              ),
            )
          else
            Wrap(
              spacing: 15, runSpacing: 15,
              children: _numeros.map((numData) => _tarjetaContacto(numData)).toList(),
            ),
          
          const SizedBox(height: 40),
          
          // --- BOTÓN DE GUARDAR ---
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 24)
                ),
                onPressed: _estaGuardando ? null : _guardar,
                icon: _estaGuardando 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                  : const Icon(Icons.save_rounded),
                label: Text(_estaGuardando ? 'Guardando...' : 'Guardar Directorio', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
              ),
            ),
          )
        ],
      ),
    );
  }

  // Diseño individual de cada número registrado
  Widget _tarjetaContacto(Map<String, dynamic> numData) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB), 
        borderRadius: BorderRadius.circular(16), 
        border: Border.all(color: Colors.grey[200]!)
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.person_rounded, color: Color(0xFF10B981), size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(numData['nombre'] ?? 'Sin nombre', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF1F2937))),
              Text('+${numData['numero']}', style: GoogleFonts.inter(color: const Color(0xFF10B981), fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(width: 20),
          InkWell(
            onTap: () => setState(() => _numeros.remove(numData)),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
            ),
          )
        ],
      ),
    );
  }
}
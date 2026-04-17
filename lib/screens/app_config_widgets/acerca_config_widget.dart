// lib/screens/app_config_widgets/acerca_config_widget.dart

import 'package:flutter/material.dart';
import '../../services/app_config_service.dart';

class AcercaConfigWidget extends StatefulWidget {
  const AcercaConfigWidget({super.key});

  @override
  State<AcercaConfigWidget> createState() => _AcercaConfigWidgetState();
}

class _AcercaConfigWidgetState extends State<AcercaConfigWidget> {
  final AppConfigService _configService = AppConfigService();
  final TextEditingController _textoCtrl = TextEditingController();
  bool _estaGuardando = false;

  @override
  void initState() {
    super.initState();
    _cargarDatosActuales();
  }

  Future<void> _cargarDatosActuales() async {
    final doc = await _configService.getConfigData();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _textoCtrl.text = data['acerca_de_nosotros'] ?? '';
      });
    }
  }

  Future<void> _guardar() async {
    setState(() => _estaGuardando = true);
    try {
      await _configService.saveAcercaDeNosotros(_textoCtrl.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Acerca de Nosotros actualizado'), backgroundColor: Colors.teal));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _estaGuardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue, size: 28),
              SizedBox(width: 10),
              Text('Acerca de Nosotros (Historia / Misión)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 15),
          const Text('Este texto aparecerá en la sección "Nosotros" de la app del cliente.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 20),
          TextField(
            controller: _textoCtrl,
            maxLines: 6,
            decoration: const InputDecoration(hintText: 'Ej: Productores Bojo es una cooperativa nacida en Sanare...', border: OutlineInputBorder()),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
              onPressed: _estaGuardando ? null : _guardar,
              icon: _estaGuardando ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
              label: Text(_estaGuardando ? 'Guardando...' : 'Guardar Información'),
            ),
          ),
        ],
      ),
    );
  }
}
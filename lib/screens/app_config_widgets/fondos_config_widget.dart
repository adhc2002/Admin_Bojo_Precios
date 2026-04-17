// lib/screens/app_config_widgets/fondos_config_widget.dart

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_config_service.dart';
import '../../services/image_service.dart';

class FondosConfigWidget extends StatefulWidget {
  const FondosConfigWidget({super.key});

  @override
  State<FondosConfigWidget> createState() => _FondosConfigWidgetState();
}

class _FondosConfigWidgetState extends State<FondosConfigWidget> {
  final AppConfigService _configService = AppConfigService();
  final ImageService _imageService = ImageService();
  bool _estaGuardando = false;

  String _urlManana = 'https://images.unsplash.com/photo-1500382017468-9049fed747ef?q=80&w=800';
  String _urlTarde = 'https://images.unsplash.com/photo-1471922694854-ff1b63b20054?q=80&w=800';
  String _urlNoche = 'https://images.unsplash.com/photo-1472214103451-9374bd1c798e?q=80&w=800';

  XFile? _nuevaManana;
  XFile? _nuevaTarde;
  XFile? _nuevaNoche;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final doc = await _configService.getConfigData();
    if (doc.exists && doc.data() != null) {
      final data = doc.data() as Map<String, dynamic>;
      if (data.containsKey('fondos_dinamicos')) {
        setState(() {
          _urlManana = data['fondos_dinamicos']['manana'] ?? _urlManana;
          _urlTarde = data['fondos_dinamicos']['tarde'] ?? _urlTarde;
          _urlNoche = data['fondos_dinamicos']['noche'] ?? _urlNoche;
        });
      }
    }
  }

  Future<void> _seleccionarImagen(String momento) async {
    final imagen = await _imageService.pickImage();
    if (imagen != null) {
      setState(() {
        if (momento == 'manana') _nuevaManana = imagen;
        if (momento == 'tarde') _nuevaTarde = imagen;
        if (momento == 'noche') _nuevaNoche = imagen;
      });
    }
  }

  Future<void> _guardarFondos() async {
    setState(() => _estaGuardando = true);
    try {
      String finalManana = _urlManana;
      String finalTarde = _urlTarde;
      String finalNoche = _urlNoche;

      // Subimos las imágenes nuevas si seleccionó alguna
      if (_nuevaManana != null) finalManana = await _imageService.uploadImageToCloudinary(_nuevaManana!) ?? finalManana;
      if (_nuevaTarde != null) finalTarde = await _imageService.uploadImageToCloudinary(_nuevaTarde!) ?? finalTarde;
      if (_nuevaNoche != null) finalNoche = await _imageService.uploadImageToCloudinary(_nuevaNoche!) ?? finalNoche;

      await _configService.saveFondosPorHora(finalManana, finalTarde, finalNoche);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Fondos de Horario actualizados'), backgroundColor: Colors.teal));
        setState(() {
          _urlManana = finalManana; _nuevaManana = null;
          _urlTarde = finalTarde; _nuevaTarde = null;
          _urlNoche = finalNoche; _nuevaNoche = null;
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _estaGuardando = false);
    }
  }

  Widget _tarjetaFondo(String titulo, String horario, String urlActual, XFile? nuevaImg, VoidCallback onSeleccionar) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey[200]!)),
        child: Column(
          children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(horario, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            const SizedBox(height: 10),
            Container(
              height: 120,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: Colors.grey[300]),
              clipBehavior: Clip.hardEdge,
              child: nuevaImg != null 
                ? const Center(child: Text('Nueva imagen lista\npara guardar', textAlign: TextAlign.center, style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)))
                : Image.network(urlActual, fit: BoxFit.cover, width: double.infinity),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: onSeleccionar, icon: const Icon(Icons.upload, size: 16), label: const Text('Cambiar'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey, foregroundColor: Colors.white),
            )
          ],
        ),
      ),
    );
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
              Icon(Icons.access_time_filled, color: Colors.blueGrey, size: 28),
              SizedBox(width: 10),
              Text('Fondos Dinámicos por Horario', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          const Text('La app cambiará su fondo de pantalla automáticamente dependiendo de la hora del día en el teléfono del cliente.', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 20),
          
          Row(
            children: [
              _tarjetaFondo('Mañana', '5:00 AM - 11:59 AM', _urlManana, _nuevaManana, () => _seleccionarImagen('manana')),
              _tarjetaFondo('Tarde', '12:00 PM - 5:59 PM', _urlTarde, _nuevaTarde, () => _seleccionarImagen('tarde')),
              _tarjetaFondo('Noche', '6:00 PM - 4:59 AM', _urlNoche, _nuevaNoche, () => _seleccionarImagen('noche')),
            ],
          ),
          
          const SizedBox(height: 25),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15)),
              onPressed: _estaGuardando ? null : _guardarFondos,
              icon: _estaGuardando ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
              label: Text(_estaGuardando ? 'Subiendo imágenes...' : 'Guardar y Aplicar', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../models/ubicacion_inventario_model.dart';
import '../services/ubicaciones_inventario_service.dart';

class UbicacionesConsolidadasSheet extends StatefulWidget {
  final String sede;
  final UbicacionesInventarioService service;

  const UbicacionesConsolidadasSheet({
    super.key,
    required this.sede,
    required this.service,
  });

  @override
  State<UbicacionesConsolidadasSheet> createState() =>
      _UbicacionesConsolidadasSheetState();
}

class _UbicacionesConsolidadasSheetState
    extends State<UbicacionesConsolidadasSheet> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        height: MediaQuery.sizeOf(context).height * .88,
        decoration: const BoxDecoration(
          color: Color(0xFFF6F8FB),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD7DDE5),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ubicaciones consolidadas',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Administra nombres y alias sin cambiar el flujo de los socios.',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _crear,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Nueva'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder(
                stream: widget.service.stream(widget.sede),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Text(
                          'Todavía no hay ubicaciones consolidadas.\n\nCréelas aquí y luego agrega los nombres que los socios suelen escribir como alias.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, height: 1.5),
                        ),
                      ),
                    );
                  }
                  final locations = docs
                      .map((d) => UbicacionInventario.fromDocument(d))
                      .toList();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
                    itemCount: locations.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _LocationCard(
                      location: locations[i],
                      onEdit: () => _editar(locations[i]),
                      onToggle: () => _toggle(locations[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _crear() async => _form();

  Future<void> _editar(UbicacionInventario location) async =>
      _form(location: location);

  Future<void> _toggle(UbicacionInventario location) async {
    try {
      if (location.activa) {
        await widget.service.eliminarLogicamente(
          sede: widget.sede,
          id: location.id,
        );
      } else {
        await widget.service.restaurar(sede: widget.sede, id: location.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar: $e')),
        );
      }
    }
  }

  Future<void> _form({UbicacionInventario? location}) async {
    final nameCtrl = TextEditingController(text: location?.nombre ?? '');
    final nombre = location?.nombre ?? '';
    final aliasCtrl = TextEditingController(
      text: location?.alias.where((e) => e.trim() != nombre.trim()).join(', ') ?? '',
    );

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(location == null ? 'Nueva ubicación' : 'Editar ubicación'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre consolidado',
                  hintText: 'Ej.: Depósito',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: aliasCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alias que pueden escribir los socios',
                  hintText: 'Ej.: Bodega, Deposito, Depósito principal',
                  helperText: 'Sepáralos con comas. El nombre consolidado también se reconocerá.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'nombre': nameCtrl.text.trim(),
              'alias': aliasCtrl.text.trim(),
            }),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    aliasCtrl.dispose();
    if (result == null || result['nombre']!.isEmpty) return;

    final aliases = result['alias']!
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    try {
      await widget.service.guardar(
        sede: widget.sede,
        id: location?.id,
        nombre: result['nombre']!,
        alias: aliases,
        activa: location?.activa ?? true,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $e')),
        );
      }
    }
  }
}

class _LocationCard extends StatelessWidget {
  final UbicacionInventario location;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  const _LocationCard({
    required this.location,
    required this.onEdit,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.place_rounded, color: Color(0xFF0284C7)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(location.nombre, style: const TextStyle(fontWeight: FontWeight.w900)),
                    Text(
                      location.activa ? 'Activa' : 'Desactivada',
                      style: TextStyle(
                        color: location.activa ? Colors.green.shade700 : Colors.grey,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(onPressed: onEdit, tooltip: 'Editar', icon: const Icon(Icons.edit_rounded)),
              IconButton(
                onPressed: onToggle,
                tooltip: location.activa ? 'Desactivar' : 'Activar',
                icon: Icon(location.activa ? Icons.visibility_off_rounded : Icons.visibility_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            location.alias.isEmpty ? 'Sin alias configurados.' : location.alias.join(' · '),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.35),
          ),
        ],
      ),
    );
  }
}

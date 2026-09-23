import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DeliveryOperativaSection extends StatefulWidget {
  const DeliveryOperativaSection({super.key});

  @override
  State<DeliveryOperativaSection> createState() =>
      _DeliveryOperativaSectionState();
}

class _DeliveryOperativaSectionState extends State<DeliveryOperativaSection> {
  static const _navy = Color(0xFF0F172A);
  static const _orange = Color(0xFFEA580C);
  static const _green = Color(0xFF15803D);

  String _filter = 'Todos';

  CollectionReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection('asociados');

  List<String> _functions(Map<String, dynamic> data) {
    final raw = data['funciones'];
    if (raw is List) {
      final values = raw
          .map((e) => e.toString().trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
      if (values.isNotEmpty) return values;
    }

    final role = data['rol']?.toString().trim().toLowerCase();
    if (role == 'delivery') return const ['delivery'];
    if (role == 'cajero') return const ['caja'];
    if (role == 'asociado' || role == null || role.isEmpty) {
      return const ['inventario'];
    }
    return [role];
  }

  Map<String, dynamic> _delivery(Map<String, dynamic> data) {
    final raw = data['delivery'];
    final value = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    value['habilitado'] = value['habilitado'] == true ||
        _functions(data).contains('delivery');
    value['disponible'] = value['disponible'] == true;
    value['zona_ids'] = (value['zona_ids'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    return value;
  }

  Future<void> _toggleAvailability(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, dynamic> data,
    bool value,
  ) async {
    final delivery = _delivery(data);
    if (delivery['habilitado'] != true) return;
    await doc.reference.update({
      'delivery.disponible': value,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _toggleEnabled(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, dynamic> data,
    bool enabled,
  ) async {
    final functions = _functions(data).toSet();
    final delivery = _delivery(data);

    if (enabled) {
      functions.add('delivery');
      delivery['habilitado'] = true;
    } else {
      functions.remove('delivery');
      if (functions.isEmpty) functions.add('inventario');
      delivery['habilitado'] = false;
      delivery['disponible'] = false;
    }

    await doc.reference.update({
      'funciones': functions.toList(),
      'rol': functions.contains('caja')
          ? 'caja'
          : functions.contains('delivery')
              ? 'delivery'
              : functions.first,
      'delivery': delivery,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _showZoneSummary(Map<String, dynamic> data) async {
    final delivery = _delivery(data);
    final ids = (delivery['zona_ids'] as List).toSet();
    if (ids.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Este asociado no tiene zonas asignadas.')),
        );
      }
      return;
    }

    final snap = await FirebaseFirestore.instance
        .collection('delivery_zonas')
        .get();
    final names = snap.docs
        .where((d) => ids.contains(d.id))
        .map((d) => d.data()['nombre']?.toString() ?? 'Zona')
        .toList();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Zonas de cobertura'),
        content: SizedBox(
          width: 360,
          child: names.isEmpty
              ? const Text('Las zonas asignadas ya no están activas o fueron retiradas.')
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: names
                      .map((name) => Chip(
                            avatar: const Icon(Icons.location_on_outlined, size: 16),
                            label: Text(name),
                          ))
                      .toList(),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _snack(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFB91C1C) : _navy,
        content: Text(text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FA),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ref.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('No se pudo cargar el personal de Delivery.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs.where((d) {
            final data = d.data();
            final functions = _functions(data);
            final delivery = _delivery(data);
            return functions.contains('delivery') || delivery['habilitado'] == true;
          }).toList();

          docs.sort((a, b) =>
              (a.data()['nombre'] ?? '').toString().toLowerCase().compareTo(
                    (b.data()['nombre'] ?? '').toString().toLowerCase(),
                  ));

          final allDeliveryDocs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(docs);
          final active = allDeliveryDocs.where((d) => d.data()['activo'] == true).length;
          final available = allDeliveryDocs.where((d) {
            final data = d.data();
            return data['activo'] == true && _delivery(data)['disponible'] == true;
          }).length;
          final onRoute = allDeliveryDocs.where((d) => _delivery(d.data())['estado_operativo'] == 'en_ruta').length;

          if (_filter == 'Activos') {
            docs = docs.where((d) => d.data()['activo'] == true).toList();
          } else if (_filter == 'Disponibles') {
            docs = docs.where((d) => d.data()['activo'] == true && _delivery(d.data())['disponible'] == true).toList();
          } else if (_filter == 'No disponibles') {
            docs = docs.where((d) => d.data()['activo'] == true && _delivery(d.data())['disponible'] != true).toList();
          }

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Operación de Delivery', style: GoogleFonts.dmSans(fontWeight: FontWeight.w900, fontSize: 24, color: _navy)),
                        const SizedBox(height: 4),
                        Text('Activa o pausa la función y controla quién puede recibir pedidos en este momento.', style: GoogleFonts.dmSans(color: const Color(0xFF64748B))),
                      ]),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 12, runSpacing: 12, children: [
                  _Metric(label: 'Habilitados', value: '${allDeliveryDocs.length}', icon: Icons.motorcycle_rounded, color: _orange),
                  _Metric(label: 'Activos', value: '$active', icon: Icons.verified_user_rounded, color: _green),
                  _Metric(label: 'Disponibles ahora', value: '$available', icon: Icons.bolt_rounded, color: const Color(0xFF2563EB)),
                  _Metric(label: 'En ruta', value: '$onRoute', icon: Icons.route_rounded, color: const Color(0xFF7C3AED)),
                ]),
                const SizedBox(height: 16),
                Wrap(spacing: 8, children: [
                  for (final option in const ['Todos', 'Activos', 'Disponibles', 'No disponibles'])
                    ChoiceChip(label: Text(option), selected: _filter == option, onSelected: (_) => setState(() => _filter = option)),
                ]),
                const SizedBox(height: 16),
                Expanded(
                  child: docs.isEmpty
                      ? Center(child: Text('No hay deliveries para mostrar con este filtro.', style: GoogleFonts.dmSans(color: const Color(0xFF64748B))))
                      : ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final data = doc.data();
                            final delivery = _delivery(data);
                            final enabled = delivery['habilitado'] == true;
                            final availableNow = delivery['disponible'] == true;
                            final activeAccount = data['activo'] == true;
                            final zones = (delivery['zona_ids'] as List).length;
                            final vehicle = delivery['vehiculo']?.toString() ?? 'Moto';
                            final plate = delivery['placa']?.toString() ?? 'Sin placa';

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE2E8F0))),
                              child: Row(
                                children: [
                                  Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: _orange.withValues(alpha: .10), shape: BoxShape.circle), child: const Icon(Icons.motorcycle_rounded, color: _orange)),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(data['nombre']?.toString() ?? 'Sin nombre', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, color: _navy)),
                                    const SizedBox(height: 3),
                                    Text('$vehicle · $plate · $zones zona(s)', style: GoogleFonts.dmSans(fontSize: 12, color: const Color(0xFF64748B))),
                                    const SizedBox(height: 8),
                                    Row(children: [
                                      _Badge(text: activeAccount ? 'Cuenta activa' : 'Cuenta inactiva', color: activeAccount ? _green : const Color(0xFF64748B)),
                                      const SizedBox(width: 6),
                                      _Badge(text: !enabled ? 'Delivery desactivado' : availableNow ? 'Disponible' : 'No disponible', color: !enabled ? const Color(0xFF64748B) : availableNow ? _green : _orange),
                                    ]),
                                  ])),
                                  Switch.adaptive(
                                    value: enabled,
                                    onChanged: (value) async {
                                      try {
                                        await _toggleEnabled(doc, data, value);
                                      } catch (e) {
                                        _snack('No se pudo cambiar Delivery: $e', error: true);
                                      }
                                    },
                                  ),
                                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                    Text('Delivery', style: GoogleFonts.dmSans(fontSize: 11, color: const Color(0xFF64748B))),
                                    if (enabled)
                                      Switch.adaptive(
                                        value: availableNow,
                                        onChanged: activeAccount ? (value) => _toggleAvailability(doc, data, value) : null,
                                      ),
                                  ]),
                                  IconButton(onPressed: () => _showZoneSummary(data), tooltip: 'Ver zonas', icon: const Icon(Icons.location_on_outlined)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _Metric({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 9),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: GoogleFonts.dmSans(fontWeight: FontWeight.w900, fontSize: 18, color: const Color(0xFF0F172A))), Text(label, style: GoogleFonts.dmSans(fontSize: 10, color: const Color(0xFF64748B)))]),
        ]),
      );
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .08), borderRadius: BorderRadius.circular(20)), child: Text(text, style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w700, color: color)));
}

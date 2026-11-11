import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/callable_service.dart';

class AsociadosPersonalSection extends StatefulWidget {
  const AsociadosPersonalSection({super.key});

  @override
  State<AsociadosPersonalSection> createState() =>
      _AsociadosPersonalSectionState();
}

class _AsociadosPersonalSectionState extends State<AsociadosPersonalSection> {
  static const _navy = Color(0xFF0F172A);
  static const _green = Color(0xFF15803D);
  static const _orange = Color(0xFFEA580C);
  static const _paper = Color(0xFFF5F7FA);

  final _searchController = TextEditingController();
  String _filter = 'Todos';
  bool _showInactive = true;
  bool _migrandoPines = false;

  CollectionReference<Map<String, dynamic>> get _ref =>
      FirebaseFirestore.instance.collection('asociados');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

    final legacy = data['rol']?.toString().trim().toLowerCase();
    if (legacy == null || legacy.isEmpty) return const ['inventario'];
    if (legacy == 'cajero') return const ['caja'];
    if (legacy == 'asociado') return const ['inventario'];
    return [legacy];
  }

  Map<String, dynamic> _deliveryData(Map<String, dynamic> data) {
    final raw = data['delivery'];
    final delivery = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};

    // Compatibilidad: si el documento ya tenía la función delivery,
    // se considera habilitada aunque no exista el nuevo campo.
    delivery['habilitado'] =
        delivery['habilitado'] == true || _functions(data).contains('delivery');
    delivery['disponible'] = delivery['disponible'] == true;
    delivery['zona_ids'] =
        (delivery['zona_ids'] as List?)?.map((e) => e.toString()).toList() ??
        <String>[];
    return delivery;
  }

  String _legacyRole(List<String> functions) {
    if (functions.contains('caja')) return 'caja';
    if (functions.contains('delivery')) return 'delivery';
    return functions.isEmpty ? 'inventario' : functions.first;
  }

  Future<bool> _cedulaDisponible(String cedula, {String? excludingId}) async {
    final normalized = cedula.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final result = await _ref
        .where('cedula', isEqualTo: cedula.trim())
        .limit(5)
        .get();
    return !result.docs.any((doc) => doc.id != excludingId);
  }

  Future<String> _save({String? id, required Map<String, dynamic> data}) async {
    if (id == null) {
      final doc = await _ref.add(data);
      return doc.id;
    } else {
      await _ref.doc(id).update(data);
      return id;
    }
  }

  Future<void> _guardarPin(String asociadoId, String pin) async {
    await llamarFuncion('definirPinAsociado', {
      'asociadoId': asociadoId,
      'pin': pin.trim(),
    });
  }

  Future<void> _migrarPines() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Proteger los PIN de acceso'),
        content: const Text(
          'Se guardarán los PIN actuales como hashes privados y se eliminarán de las fichas de personal. Después, cada socio ingresará con su cédula y PIN. Esta operación no cambia ni restablece los PIN.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Proteger PIN'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted || _migrandoPines) return;

    setState(() => _migrandoPines = true);
    try {
      final data = await llamarFuncion<Map<String, dynamic>>(
        'migrarCredencialesAsociados',
      ).timeout(const Duration(seconds: 90));
      final migrados = (data?['migrated'] as num?)?.toInt() ?? 0;
      _snack(
        migrados == 0
            ? 'No había PIN en texto claro por migrar.'
            : 'Se protegieron $migrados PIN. Ya pueden iniciar sesión con cédula y PIN.',
      );
    } on FuncionException catch (error) {
      _snack(error.message, error: true);
    } catch (error) {
      _snack('No se pudieron migrar los PIN: $error', error: true);
    } finally {
      if (mounted) setState(() => _migrandoPines = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFB91C1C) : _navy,
        content: Text(
          message,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _openEditor({String? id, Map<String, dynamic>? data}) async {
    final result = await showDialog<_AsociadoDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AsociadoEditorDialog(initial: data, existingId: id),
    );

    if (result == null) return;

    try {
      if (!await _cedulaDisponible(result.cedula, excludingId: id)) {
        _snack('Ya existe un asociado con esa cédula.', error: true);
        return;
      }

      final functions = result.functions.toSet().toList();
      final delivery = <String, dynamic>{
        ...result.delivery,
        'habilitado': functions.contains('delivery'),
        'disponible': functions.contains('delivery')
            ? result.delivery['disponible'] == true
            : false,
        'zona_ids':
            (result.delivery['zona_ids'] as List?)?.toList() ??
            const <String>[],
      };

      final payload = <String, dynamic>{
        'nombre': result.nombre,
        'cedula': result.cedula,
        'sede': result.sede,
        'funciones': functions,
        'rol': _legacyRole(functions),
        'activo': result.activo,
        'estado': result.activo ? 'activo' : 'inactivo',
        'whatsapp': result.whatsapp.isEmpty ? null : result.whatsapp,
        'delivery': delivery,
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (result.paymentData != null) {
        payload['pago_movil'] = result.paymentData;
      }

      if (id == null) {
        payload['fecha_registro'] = FieldValue.serverTimestamp();
        payload['ultima_conexion'] = null;
      }

      final savedId = await _save(id: id, data: payload);
      if (result.newPin.trim().isNotEmpty) {
        await _guardarPin(savedId, result.newPin);
      }
      _snack(
        id == null
            ? 'Asociado creado correctamente.'
            : 'Cambios guardados correctamente.',
      );
    } catch (e) {
      _snack('No se pudo guardar el asociado: $e', error: true);
    }
  }

  Future<void> _openDeliveryEditor() async {
    final result = await showDialog<_DeliveryDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeliveryEditorDialog(),
    );

    if (result == null) return;

    try {
      if (!await _cedulaDisponible(result.cedula)) {
        _snack('Ya existe un asociado con esa cédula.', error: true);
        return;
      }

      final delivery = <String, dynamic>{
        'habilitado': true,
        'disponible': true,
        'tipo_vehiculo': 'moto',
        'vehiculo': result.moto,
        'placa': result.placa.toUpperCase(),
        'zona_ids': result.zonaIds,
      };

      final payload = <String, dynamic>{
        'nombre': result.nombre,
        'cedula': result.cedula,
        'sede': result.sede,
        'funciones': ['delivery'],
        'rol': 'delivery',
        'activo': true,
        'estado': 'activo',
        'whatsapp': result.whatsapp.isEmpty ? null : result.whatsapp,
        'delivery': delivery,
        'fecha_registro': FieldValue.serverTimestamp(),
        'ultima_conexion': null,
      };

      final savedId = await _save(data: payload);
      await _guardarPin(savedId, result.pin);
      _snack('Delivery registrado correctamente.');
    } catch (e) {
      _snack('No se pudo guardar el delivery: $e', error: true);
    }
  }

  Future<void> _toggleDelivery(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, dynamic> data,
  ) async {
    final currentFunctions = _functions(data).toSet();
    final enabled = currentFunctions.contains('delivery');
    final delivery = _deliveryData(data);

    if (enabled) {
      currentFunctions.remove('delivery');
      delivery['habilitado'] = false;
      delivery['disponible'] = false;
    } else {
      final vehicle = delivery['vehiculo']?.toString().trim() ?? '';
      final plate = delivery['placa']?.toString().trim() ?? '';
      final zones = (delivery['zona_ids'] as List?) ?? const <dynamic>[];
      if (vehicle.isEmpty || plate.isEmpty || zones.isEmpty) {
        _snack(
          'Completa vehículo, placa y zonas en Editar antes de activar Delivery.',
          error: true,
        );
        return;
      }
      currentFunctions.add('delivery');
      delivery['habilitado'] = true;
    }

    await doc.reference.update({
      'funciones': currentFunctions.toList(),
      'rol': _legacyRole(currentFunctions.toList()),
      'delivery': delivery,
      'updated_at': FieldValue.serverTimestamp(),
    });

    _snack(
      enabled
          ? 'Delivery desactivado para ${data['nombre'] ?? 'el asociado'}.'
          : 'Delivery activado para ${data['nombre'] ?? 'el asociado'}.',
    );
  }

  Future<void> _toggleActive(
    DocumentSnapshot<Map<String, dynamic>> doc,
    Map<String, dynamic> data,
  ) async {
    final active = data['activo'] == true;
    await doc.reference.update({
      'activo': !active,
      'estado': !active ? 'activo' : 'inactivo',
      if (active) 'delivery.disponible': false,
      'updated_at': FieldValue.serverTimestamp(),
    });
    _snack(!active ? 'Asociado activado.' : 'Asociado desactivado.');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _paper,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ref.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorState(
              message: 'No se pudo cargar la lista de asociados.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            final aName = (a.data()['nombre'] ?? '').toString().toLowerCase();
            final bName = (b.data()['nombre'] ?? '').toString().toLowerCase();
            return aName.compareTo(bName);
          });

          final query = _searchController.text.trim().toLowerCase();
          docs = docs.where((doc) {
            final data = doc.data();
            final functions = _functions(data);
            final active = data['activo'] == true;
            final matchesStatus = _showInactive || active;
            final matchesFilter =
                _filter == 'Todos' ||
                (_filter == 'Activos' && active) ||
                (_filter == 'Inactivos' && !active) ||
                (_filter == 'Cajeros' && functions.contains('caja')) ||
                (_filter == 'Delivery' && functions.contains('delivery')) ||
                (_filter == 'Multifunción' && functions.length > 1);
            final haystack = [
              data['nombre'],
              data['cedula'],
              data['whatsapp'],
              data['sede'],
            ].whereType<Object>().join(' ').toLowerCase();
            return matchesStatus &&
                matchesFilter &&
                (query.isEmpty || haystack.contains(query));
          }).toList();

          final total = snapshot.data!.docs.length;
          final activos = snapshot.data!.docs
              .where((d) => d.data()['activo'] == true)
              .length;
          final deliveries = snapshot.data!.docs
              .where((d) => _functions(d.data()).contains('delivery'))
              .length;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personal',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: _navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Una sola ficha por persona. Las funciones determinan qué puede hacer.',
                                  style: GoogleFonts.dmSans(
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () => _openEditor(),
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text('Nuevo asociado'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () => _openDeliveryEditor(),
                            style: FilledButton.styleFrom(
                              backgroundColor: _orange,
                            ),
                            icon: const Icon(Icons.motorcycle_rounded),
                            label: const Text('Nuevo Delivery'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: _migrandoPines ? null : _migrarPines,
                          icon: _migrandoPines
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.lock_reset_rounded, size: 18),
                          label: Text(
                            _migrandoPines
                                ? 'Protegiendo PIN…'
                                : 'Proteger PIN existentes',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _green,
                            side: BorderSide(
                              color: _green.withValues(alpha: .35),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _StatCard(
                            label: 'Total',
                            value: '$total',
                            icon: Icons.groups_rounded,
                          ),
                          _StatCard(
                            label: 'Activos',
                            value: '$activos',
                            icon: Icons.verified_user_rounded,
                            color: _green,
                          ),
                          _StatCard(
                            label: 'Con Delivery',
                            value: '$deliveries',
                            icon: Icons.motorcycle_rounded,
                            color: _orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search_rounded),
                                hintText:
                                    'Buscar por nombre, cédula, WhatsApp o sede...',
                                suffixIcon: _searchController.text.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                        icon: const Icon(Icons.clear_rounded),
                                      ),
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilterChip(
                            label: const Text('Mostrar inactivos'),
                            selected: _showInactive,
                            onSelected: (value) =>
                                setState(() => _showInactive = value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final filter in const [
                              'Todos',
                              'Activos',
                              'Inactivos',
                              'Cajeros',
                              'Delivery',
                              'Multifunción',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(filter),
                                  selected: _filter == filter,
                                  onSelected: (_) =>
                                      setState(() => _filter = filter),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (docs.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
                  sliver: SliverList.separated(
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      return _AsociadoCard(
                        doc: doc,
                        functions: _functions(doc.data()),
                        delivery: _deliveryData(doc.data()),
                        onEdit: () => _openEditor(id: doc.id, data: doc.data()),
                        onToggleDelivery: () =>
                            _toggleDelivery(doc, doc.data()),
                        onToggleActive: () => _toggleActive(doc, doc.data()),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AsociadoCard extends StatelessWidget {
  static const _navy = Color(0xFF0F172A);
  static const _blue = Color(0xFF2563EB);
  static const _orange = Color(0xFFEA580C);
  static const _green = Color(0xFF15803D);

  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final List<String> functions;
  final Map<String, dynamic> delivery;
  final VoidCallback onEdit;
  final VoidCallback onToggleDelivery;
  final VoidCallback onToggleActive;

  const _AsociadoCard({
    required this.doc,
    required this.functions,
    required this.delivery,
    required this.onEdit,
    required this.onToggleDelivery,
    required this.onToggleActive,
  });

  String _label(String value) {
    switch (value) {
      case 'caja':
        return 'Cajero';
      case 'delivery':
        return 'Delivery';
      case 'inventario':
        return 'Inventario';
      default:
        return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final active = data['activo'] == true;
    final deliveryEnabled = functions.contains('delivery');
    final deliveryAvailable = delivery['disponible'] == true;
    final nombre = data['nombre']?.toString() ?? 'Sin nombre';
    final initial = nombre.trim().isEmpty
        ? '?'
        : nombre.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B0F172A),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: _blue.withValues(alpha: .10),
                child: Text(
                  initial,
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w800,
                    color: _blue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        color: _navy,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${data['cedula'] ?? 'Sin cédula'} · ${data['sede'] ?? 'Sin sede'}',
                      style: GoogleFonts.dmSans(
                        color: const Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  active ? 'ACTIVO' : 'INACTIVO',
                  style: GoogleFonts.dmSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: active ? _green : const Color(0xFF64748B),
                  ),
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Editar asociado',
                icon: const Icon(Icons.edit_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'active') onToggleActive();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'active',
                    child: Text(
                      active ? 'Desactivar asociado' : 'Activar asociado',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: functions
                  .map(
                    (fn) => _FunctionBadge(
                      label: _label(fn),
                      delivery: fn == 'delivery',
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: deliveryEnabled
                  ? _orange.withValues(alpha: .05)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: deliveryEnabled
                    ? _orange.withValues(alpha: .18)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: deliveryEnabled
                        ? _orange.withValues(alpha: .12)
                        : const Color(0xFFE2E8F0),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.motorcycle_rounded,
                    color: deliveryEnabled ? _orange : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery',
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.w800,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        deliveryEnabled
                            ? '${delivery['vehiculo'] ?? 'Moto'} · ${delivery['placa'] ?? 'Sin placa'} · ${(delivery['zona_ids'] as List?)?.length ?? 0} zona(s)'
                            : 'Función desactivada',
                        style: GoogleFonts.dmSans(
                          color: const Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (deliveryEnabled)
                  Switch.adaptive(
                    value: deliveryAvailable,
                    onChanged: active
                        ? (value) async {
                            await doc.reference.update({
                              'delivery.disponible': value,
                              'updated_at': FieldValue.serverTimestamp(),
                            });
                          }
                        : null,
                  ),
                const SizedBox(width: 4),
                OutlinedButton.icon(
                  onPressed: onToggleDelivery,
                  icon: Icon(
                    deliveryEnabled
                        ? Icons.power_settings_new_rounded
                        : Icons.add_rounded,
                    size: 18,
                  ),
                  label: Text(deliveryEnabled ? 'Desactivar' : 'Activar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: deliveryEnabled ? _orange : _green,
                    side: BorderSide(
                      color: (deliveryEnabled ? _orange : _green).withValues(
                        alpha: .35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FunctionBadge extends StatelessWidget {
  final String label;
  final bool delivery;
  const _FunctionBadge({required this.label, required this.delivery});

  @override
  Widget build(BuildContext context) {
    final color = delivery ? const Color(0xFFEA580C) : const Color(0xFF2563EB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            delivery ? Icons.motorcycle_rounded : Icons.work_outline_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final accent = color ?? const Color(0xFF2563EB);
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.groups_outlined, size: 54, color: Color(0xFF94A3B8)),
        const SizedBox(height: 10),
        Text(
          'No hay asociados que coincidan con el filtro.',
          style: GoogleFonts.dmSans(color: const Color(0xFF64748B)),
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});
  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}

class _AsociadoDraft {
  final String nombre;
  final String cedula;
  final String whatsapp;
  final String sede;
  final String newPin;
  final bool activo;
  final List<String> functions;
  final String? paymentData;
  final Map<String, dynamic> delivery;

  const _AsociadoDraft({
    required this.nombre,
    required this.cedula,
    required this.whatsapp,
    required this.sede,
    required this.newPin,
    required this.activo,
    required this.functions,
    required this.paymentData,
    required this.delivery,
  });
}

class _AsociadoEditorDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;
  final String? existingId;

  const _AsociadoEditorDialog({this.initial, this.existingId});

  @override
  State<_AsociadoEditorDialog> createState() => _AsociadoEditorDialogState();
}

class _AsociadoEditorDialogState extends State<_AsociadoEditorDialog> {
  static const _navy = Color(0xFF0F172A);
  static const _blue = Color(0xFF2563EB);
  static const _orange = Color(0xFFEA580C);
  static const _green = Color(0xFF15803D);

  late final TextEditingController _name;
  late final TextEditingController _cedula;
  late final TextEditingController _whatsapp;
  late final TextEditingController _pin;
  late final TextEditingController _vehicle;
  late final TextEditingController _plate;
  late final TextEditingController _bank;
  late final TextEditingController _payId;
  late final TextEditingController _payPhone;
  late final TextEditingController _account;

  late Set<String> _functions;
  late Set<String> _zones;
  late String _sede;
  late bool _active;
  late bool _deliveryAvailable;
  String _paymentType = 'pago_movil';
  bool _saving = false;

  List<String> get _legacyFunctions {
    final raw = widget.initial?['funciones'];
    if (raw is List && raw.isNotEmpty)
      return raw.map((e) => e.toString().toLowerCase()).toSet().toList();
    final role = widget.initial?['rol']?.toString().toLowerCase();
    if (role == null || role.isEmpty) return ['inventario'];
    if (role == 'cajero') return ['caja'];
    if (role == 'asociado') return ['inventario'];
    return [role];
  }

  Map<String, dynamic> get _legacyDelivery {
    final raw = widget.initial?['delivery'];
    final delivery = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final isDelivery = _legacyFunctions.contains('delivery');
    delivery['zona_ids'] =
        (delivery['zona_ids'] as List?)?.map((e) => e.toString()).toList() ??
        <String>[];
    delivery['habilitado'] = delivery['habilitado'] == true || isDelivery;
    return delivery;
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? const <String, dynamic>{};
    _name = TextEditingController(text: initial['nombre']?.toString() ?? '');
    _cedula = TextEditingController(text: initial['cedula']?.toString() ?? '');
    _whatsapp = TextEditingController(
      text: initial['whatsapp']?.toString() ?? '',
    );
    _pin = TextEditingController();
    _vehicle = TextEditingController(
      text: _legacyDelivery['vehiculo']?.toString() ?? 'Moto',
    );
    _plate = TextEditingController(
      text: _legacyDelivery['placa']?.toString() ?? '',
    );
    _bank = TextEditingController();
    _payId = TextEditingController();
    _payPhone = TextEditingController();
    _account = TextEditingController();
    _functions = _legacyFunctions.toSet();
    if (_functions.isEmpty) _functions.add('inventario');
    _zones = ((_legacyDelivery['zona_ids'] as List?) ?? const <dynamic>[])
        .map((e) => e.toString())
        .toSet();
    _sede = ['Sanare', 'Bojó'].contains(initial['sede'])
        ? initial['sede'].toString()
        : 'Sanare';
    _active = initial['activo'] == true;
    _deliveryAvailable = _legacyDelivery['disponible'] == true;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _cedula,
      _whatsapp,
      _pin,
      _vehicle,
      _plate,
      _bank,
      _payId,
      _payPhone,
      _account,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _hasDelivery => _functions.contains('delivery');
  bool get _hasCashier => _functions.contains('caja');

  String? _paymentData() {
    final current = widget.initial?['pago_movil']?.toString();
    if (!_hasCashier) return current;

    final bank = _bank.text.trim();
    final id = _payId.text.trim();
    if (bank.isEmpty &&
        id.isEmpty &&
        _payPhone.text.trim().isEmpty &&
        _account.text.trim().isEmpty) {
      return current;
    }

    if (bank.isEmpty || id.isEmpty) return current;
    if (_paymentType == 'pago_movil') {
      if (_payPhone.text.trim().isEmpty) return current;
      return 'Pago Móvil: $bank\nCI/RIF: $id\nTel: ${_payPhone.text.trim()}';
    }
    if (_account.text.trim().isEmpty) return current;
    return 'Transferencia: $bank\nCta: ${_account.text.trim()}\nCI/RIF: $id';
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _loadZones() async {
    final snap = await FirebaseFirestore.instance
        .collection('delivery_zonas')
        .get();
    final zones = snap.docs.where((d) => d.data()['activo'] != false).toList();
    zones.sort(
      (a, b) => (a.data()['nombre'] ?? '').toString().compareTo(
        (b.data()['nombre'] ?? '').toString(),
      ),
    );
    return zones;
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final cedula = _cedula.text.trim();

    if (name.isEmpty || cedula.isEmpty) {
      _error('Nombre y cédula son obligatorios.');
      return;
    }
    if (_functions.isEmpty) {
      _error('Selecciona al menos una función.');
      return;
    }
    if (widget.existingId == null && _pin.text.trim().isEmpty) {
      _error('Define un PIN inicial para el acceso del asociado.');
      return;
    }
    if (_hasDelivery) {
      if (_vehicle.text.trim().isEmpty || _plate.text.trim().isEmpty) {
        _error('Para activar Delivery debes indicar vehículo y placa.');
        return;
      }
      if (_zones.isEmpty) {
        _error('Selecciona al menos una zona de cobertura para Delivery.');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final delivery = <String, dynamic>{
        'habilitado': _hasDelivery,
        'disponible': _hasDelivery ? _deliveryAvailable : false,
        'tipo_vehiculo': 'moto',
        'vehiculo': _vehicle.text.trim(),
        'placa': _plate.text.trim().toUpperCase(),
        'zona_ids': _zones.toList(),
      };

      if (mounted) {
        Navigator.of(context).pop(
          _AsociadoDraft(
            nombre: name,
            cedula: cedula,
            whatsapp: _whatsapp.text.trim(),
            sede: _sede,
            newPin: _pin.text.trim(),
            activo: _active,
            functions: _functions.toList(),
            paymentData: _paymentData(),
            delivery: delivery,
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _error(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFFB91C1C),
        content: Text(message),
      ),
    );
  }

  void _toggleFunction(String value, bool selected) {
    setState(() {
      if (selected) {
        _functions.add(value);
      } else if (_functions.length > 1) {
        _functions.remove(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existingId != null;

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 760),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 20, 18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _blue.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      editing
                          ? Icons.manage_accounts_rounded
                          : Icons.person_add_alt_1_rounded,
                      color: _blue,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing ? 'Editar asociado' : 'Nuevo asociado',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'La persona tiene una sola cuenta y puede asumir varias funciones.',
                          style: GoogleFonts.dmSans(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionTitle(
                      title: 'Información básica',
                      subtitle: 'Identidad y acceso del asociado.',
                    ),
                    const SizedBox(height: 12),
                    _grid([
                      _field(
                        _name,
                        'Nombre completo',
                        Icons.person_outline_rounded,
                      ),
                      _field(
                        _cedula,
                        'Cédula',
                        Icons.badge_outlined,
                        keyboard: TextInputType.number,
                      ),
                      _field(
                        _whatsapp,
                        'WhatsApp',
                        Icons.phone_outlined,
                        keyboard: TextInputType.phone,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: _sede,
                        decoration: _decoration(
                          'Sede',
                          Icons.storefront_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Sanare',
                            child: Text('Sanare'),
                          ),
                          DropdownMenuItem(value: 'Bojó', child: Text('Bojó')),
                        ],
                        onChanged: (v) => setState(() => _sede = v ?? _sede),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    _SectionTitle(
                      title: 'Funciones',
                      subtitle:
                          'Activa una o varias. Esto reemplaza el rol único.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _roleChip(
                          'inventario',
                          'Inventario',
                          Icons.inventory_2_rounded,
                          _blue,
                        ),
                        _roleChip(
                          'caja',
                          'Cajero',
                          Icons.point_of_sale_rounded,
                          _green,
                        ),
                        _roleChip(
                          'delivery',
                          'Delivery',
                          Icons.motorcycle_rounded,
                          _orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _StatusPanel(
                      active: _active,
                      onChanged: (v) => setState(() => _active = v),
                    ),
                    if (_hasDelivery) ...[
                      const SizedBox(height: 22),
                      _SectionTitle(
                        title: 'Configuración de Delivery',
                        subtitle:
                            'El botón de activar/desactivar controla la función. La disponibilidad controla si puede recibir pedidos ahora.',
                      ),
                      const SizedBox(height: 12),
                      _grid([
                        _field(
                          _vehicle,
                          'Moto / vehículo',
                          Icons.two_wheeler_rounded,
                        ),
                        _field(_plate, 'Placa', Icons.pin_outlined),
                      ]),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _orange.withValues(alpha: .05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _orange.withValues(alpha: .15),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bolt_rounded, color: _orange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Disponible para recibir pedidos',
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w800,
                                      color: _navy,
                                    ),
                                  ),
                                  Text(
                                    'Puedes dejar Delivery habilitado pero marcarlo no disponible cuando termine su jornada o ya esté ocupado.',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 11,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: _deliveryAvailable,
                              onChanged: (v) =>
                                  setState(() => _deliveryAvailable = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FutureBuilder<
                        List<QueryDocumentSnapshot<Map<String, dynamic>>>
                      >(
                        future: _loadZones(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(18),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final zones = snapshot.data!;
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      color: _orange,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Zonas de cobertura',
                                      style: GoogleFonts.dmSans(
                                        fontWeight: FontWeight.w800,
                                        color: _navy,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${_zones.length} seleccionadas',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 11,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (zones.isEmpty)
                                  Text(
                                    'No hay zonas activas configuradas.',
                                    style: GoogleFonts.dmSans(
                                      color: const Color(0xFF64748B),
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final zone in zones)
                                        FilterChip(
                                          label: Text(
                                            zone.data()['nombre']?.toString() ??
                                                'Zona',
                                          ),
                                          selected: _zones.contains(zone.id),
                                          onSelected: (selected) => setState(
                                            () => selected
                                                ? _zones.add(zone.id)
                                                : _zones.remove(zone.id),
                                          ),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    if (_hasCashier) ...[
                      const SizedBox(height: 22),
                      _SectionTitle(
                        title: 'Datos de caja',
                        subtitle:
                            'Estos datos solo aparecen cuando la función Cajero está activa.',
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _paymentType,
                        decoration: _decoration(
                          'Tipo de pago',
                          Icons.account_balance_wallet_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'pago_movil',
                            child: Text('Pago Móvil'),
                          ),
                          DropdownMenuItem(
                            value: 'transferencia',
                            child: Text('Transferencia bancaria'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => _paymentType = v ?? _paymentType),
                      ),
                      const SizedBox(height: 12),
                      _grid([
                        _field(_bank, 'Banco', Icons.account_balance_outlined),
                        _field(
                          _payId,
                          'Cédula / RIF de pago',
                          Icons.badge_outlined,
                        ),
                        if (_paymentType == 'pago_movil')
                          _field(
                            _payPhone,
                            'Teléfono Pago Móvil',
                            Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                          )
                        else
                          _field(
                            _account,
                            'Número de cuenta',
                            Icons.numbers_rounded,
                            keyboard: TextInputType.number,
                          ),
                      ]),
                    ],
                    const SizedBox(height: 22),
                    _SectionTitle(
                      title: 'Acceso',
                      subtitle: editing
                          ? 'Deja el PIN vacío para mantener el actual.'
                          : 'Define el PIN inicial que usará el socio en el acceso interno.',
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _pin,
                      editing ? 'Nuevo PIN (opcional)' : 'PIN de acceso',
                      Icons.lock_outline_rounded,
                      obscure: true,
                      keyboard: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _saving ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(editing ? 'Guardar cambios' : 'Crear asociado'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleChip(String value, String label, IconData icon, Color color) {
    final selected = _functions.contains(value);
    return FilterChip(
      selected: selected,
      onSelected: (selected) => _toggleFunction(value, selected),
      avatar: Icon(icon, size: 18, color: selected ? Colors.white : color),
      label: Text(label),
      selectedColor: color,
      checkmarkColor: Colors.white,
      backgroundColor: color.withValues(alpha: .06),
      labelStyle: GoogleFonts.dmSans(
        color: selected ? Colors.white : _navy,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(color: color.withValues(alpha: .25)),
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final two = constraints.maxWidth >= 700;
        if (!two)
          return Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final child in children)
              SizedBox(width: (constraints.maxWidth - 12) / 2, child: child),
          ],
        );
      },
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      decoration: _decoration(label, icon),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: GoogleFonts.dmSans(
          fontWeight: FontWeight.w900,
          color: const Color(0xFF0F172A),
          fontSize: 15,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: GoogleFonts.dmSans(color: const Color(0xFF64748B), fontSize: 11),
      ),
    ],
  );
}

class _StatusPanel extends StatelessWidget {
  final bool active;
  final ValueChanged<bool> onChanged;
  const _StatusPanel({required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: active ? const Color(0xFFEFFAF1) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: active ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0),
      ),
    ),
    child: Row(
      children: [
        Icon(
          active
              ? Icons.verified_user_rounded
              : Icons.pause_circle_outline_rounded,
          color: active ? const Color(0xFF15803D) : const Color(0xFF64748B),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                active ? 'Cuenta activa' : 'Cuenta inactiva',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                active
                    ? 'El asociado puede iniciar sesión si tiene las demás condiciones de acceso.'
                    : 'El asociado conserva su historial, pero no debe poder operar.',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(value: active, onChanged: onChanged),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// FORMULARIO SIMPLIFICADO DE DELIVERY
// ═════════════════════════════════════════════════════════════════════════════

class _DeliveryDraft {
  final String nombre;
  final String cedula;
  final String whatsapp;
  final String sede;
  final String pin;
  final String moto;
  final String placa;
  final List<String> zonaIds;

  const _DeliveryDraft({
    required this.nombre,
    required this.cedula,
    required this.whatsapp,
    required this.sede,
    required this.pin,
    required this.moto,
    required this.placa,
    required this.zonaIds,
  });
}

class _DeliveryEditorDialog extends StatefulWidget {
  const _DeliveryEditorDialog();

  @override
  State<_DeliveryEditorDialog> createState() => _DeliveryEditorDialogState();
}

class _DeliveryEditorDialogState extends State<_DeliveryEditorDialog> {
  static const _navy = Color(0xFF0F172A);
  static const _orange = Color(0xFFEA580C);

  final _nameCtrl = TextEditingController();
  final _cedulaCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _motoCtrl = TextEditingController(text: 'Moto');
  final _plateCtrl = TextEditingController();

  String _sede = 'Sanare';
  Set<String> _selectedZones = {};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _cedulaCtrl,
      _whatsappCtrl,
      _pinCtrl,
      _motoCtrl,
      _plateCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _loadZones() async {
    final snap = await FirebaseFirestore.instance
        .collection('delivery_zonas')
        .get();
    final zones = snap.docs.where((d) => d.data()['activo'] != false).toList();
    zones.sort(
      (a, b) => (a.data()['nombre'] ?? '').toString().compareTo(
        (b.data()['nombre'] ?? '').toString(),
      ),
    );
    return zones;
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: const Color(0xFFB91C1C), content: Text(msg)),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final cedula = _cedulaCtrl.text.trim();
    final pin = _pinCtrl.text.trim();
    final moto = _motoCtrl.text.trim();
    final placa = _plateCtrl.text.trim();

    if (name.isEmpty || cedula.isEmpty) {
      _error('Nombre y cédula son obligatorios.');
      return;
    }
    if (pin.isEmpty) {
      _error('Define un PIN para el acceso del delivery.');
      return;
    }
    if (moto.isEmpty || placa.isEmpty) {
      _error('Indica la moto/vehículo y placa.');
      return;
    }
    if (_selectedZones.isEmpty) {
      _error('Selecciona al menos una zona de cobertura.');
      return;
    }

    setState(() => _saving = true);
    try {
      if (mounted) {
        Navigator.of(context).pop(
          _DeliveryDraft(
            nombre: name,
            cedula: cedula,
            whatsapp: _whatsappCtrl.text.trim(),
            sede: _sede,
            pin: pin,
            moto: moto,
            placa: placa.toUpperCase(),
            zonaIds: _selectedZones.toList(),
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 20, 18),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _orange.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.motorcycle_rounded, color: _orange),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nuevo Delivery',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Registro rápido: nombre, cédula, moto y zonas.',
                          style: GoogleFonts.dmSans(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(
                      _nameCtrl,
                      'Nombre completo',
                      Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _cedulaCtrl,
                      'Cédula',
                      Icons.badge_outlined,
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _whatsappCtrl,
                      'WhatsApp (opcional)',
                      Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _sede,
                      decoration: _inputDecoration(
                        'Sede',
                        Icons.storefront_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Sanare',
                          child: Text('Sanare'),
                        ),
                        DropdownMenuItem(value: 'Bojó', child: Text('Bojó')),
                      ],
                      onChanged: (v) => setState(() => _sede = v ?? _sede),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Datos del vehículo',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _motoCtrl,
                      'Moto / vehículo',
                      Icons.two_wheeler_rounded,
                    ),
                    const SizedBox(height: 12),
                    _field(_plateCtrl, 'Placa', Icons.pin_outlined),
                    const SizedBox(height: 20),
                    Text(
                      'PIN de acceso',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _pinCtrl,
                      'PIN (4-6 dígitos)',
                      Icons.lock_outline,
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    FutureBuilder<
                      List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    >(
                      future: _loadZones(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Padding(
                            padding: EdgeInsets.all(18),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final zones = snapshot.data!;
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: _orange,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Zonas de cobertura',
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w800,
                                      color: _navy,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${_selectedZones.length} seleccionadas',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 11,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (zones.isEmpty)
                                Text(
                                  'No hay zonas activas. Crea zonas primero.',
                                  style: GoogleFonts.dmSans(
                                    color: const Color(0xFF64748B),
                                  ),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final zone in zones)
                                      FilterChip(
                                        label: Text(
                                          zone.data()['nombre']?.toString() ??
                                              'Zona',
                                        ),
                                        selected: _selectedZones.contains(
                                          zone.id,
                                        ),
                                        onSelected: (selected) => setState(
                                          () => selected
                                              ? _selectedZones.add(zone.id)
                                              : _selectedZones.remove(zone.id),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _saving ? null : () => Navigator.pop(context),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'CANCELAR',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _saving ? null : _submit,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: _saving ? const Color(0xFF9CA3AF) : _orange,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'REGISTRAR DELIVERY',
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType? keyboard,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      style: GoogleFonts.dmSans(fontSize: 14, color: _navy),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.dmSans(color: const Color(0xFF94A3B8)),
        prefixIcon: Icon(icon, color: const Color(0xFF94A3B8), size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _orange, width: 1.5),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.dmSans(color: const Color(0xFF94A3B8)),
      prefixIcon: Icon(icon, color: const Color(0xFF94A3B8), size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _orange, width: 1.5),
      ),
    );
  }
}

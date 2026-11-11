import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminPedidosScreen extends StatefulWidget {
  const AdminPedidosScreen({super.key});

  @override
  State<AdminPedidosScreen> createState() => _AdminPedidosScreenState();
}

class _AdminPedidosScreenState extends State<AdminPedidosScreen> {
  final Color _colorCaja = const Color(0xFF2E7D32); // Verde Apartado
  final Color _colorDelivery = const Color(0xFFEF6C00); // Naranja Delivery
  final Color _bgColor = const Color(0xFFF4F7F4);

  // =======================================================================
  // HELPERS DE ESTADO / ESQUEMA ACTUAL
  // =======================================================================
  bool _esDelivery(Map<String, dynamic> d) =>
      (d['tipo']?.toString().toLowerCase()) == 'delivery';

  String _normalizarEstado(String raw, {String? tipo}) {
    switch (raw) {
      case 'en_espera':
        return 'pagoEnVerificacion';
      case 'armando_bolsa':
        return 'preparando';
      case 'listo':
      case 'listo_retiro':
        return tipo == 'delivery' ? 'asignadoADelivery' : 'listoParaRetiro';
      case 'en_camino':
        return 'enRuta';
      default:
        return raw;
    }
  }

  String _estado(Map<String, dynamic> d) =>
      _normalizarEstado(d['estado']?.toString() ?? '', tipo: d['tipo']?.toString());

  String _labelEstado(String e) {
    switch (e) {
      case 'pagoPendiente':
        return 'Pago Pendiente';
      case 'pagoEnVerificacion':
        return 'Pago en Verificación';
      case 'pagoRechazado':
        return 'Pago Rechazado';
      case 'pagoConfirmado':
        return 'Pago Confirmado';
      case 'preparando':
        return 'Preparando';
      case 'preparado':
        return 'Preparado';
      case 'procesadoEnCaja':
        return 'Procesado en Caja';
      case 'listoParaRetiro':
        return 'Listo para Retiro';
      case 'asignadoADelivery':
        return 'Asignado a Delivery';
      case 'enRuta':
        return 'En Ruta';
      case 'llegoAlDestino':
        return 'Llegó al Destino';
      case 'entregado':
        return 'Entregado';
      case 'finalizado':
        return 'Finalizado';
      case 'cancelado':
        return 'Cancelado';
      default:
        return e;
    }
  }

  Color _colorEstado(String e) {
    switch (e) {
      case 'pagoPendiente':
      case 'pagoEnVerificacion':
        return Colors.orange;
      case 'pagoRechazado':
        return Colors.redAccent;
      case 'pagoConfirmado':
      case 'preparando':
        return Colors.blue;
      case 'preparado':
        return Colors.teal;
      case 'procesadoEnCaja':
      case 'listoParaRetiro':
        return Colors.green;
      case 'asignadoADelivery':
        return Colors.indigo;
      case 'enRuta':
        return Colors.deepPurple;
      case 'llegoAlDestino':
        return Colors.purple;
      case 'entregado':
      case 'finalizado':
        return Colors.green.shade700;
      case 'cancelado':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  bool _cancelable(Map<String, dynamic> d) {
    final e = _estado(d);
    return e != 'cancelado' && e != 'finalizado' && e != 'entregado';
  }

  String _bs(dynamic v) => ((v ?? 0) as num).toStringAsFixed(2);

  String _fecha(Map<String, dynamic> d) {
    dynamic v = d['fecha_creacion'] ?? d['fecha'];
    if (v is Timestamp) {
      final dt = v.toDate();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Ahora';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m';
      if (diff.inHours < 24) return '${diff.inHours}h';
      return '${dt.day}/${dt.month}/${dt.year}';
    }
    return '';
  }

  // =======================================================================
  // CANCELAR PEDIDO
  // =======================================================================
  Future<void> _cancelarPedido(
    String idPedido, {
    String? motivo,
  }) async {
    final docRef =
        FirebaseFirestore.instance.collection('pedidos').doc(idPedido);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) throw Exception('Pedido no encontrado');
      final data = snap.data() ?? <String, dynamic>{};
      final estadoActual =
          _normalizarEstado(data['estado']?.toString() ?? '',
              tipo: data['tipo']?.toString());
      if (estadoActual == 'cancelado' ||
          estadoActual == 'finalizado' ||
          estadoActual == 'entregado') {
        throw Exception('El pedido ya no puede cancelarse');
      }
      final historial = data['historial'] is List
          ? List<dynamic>.from(data['historial'] as List)
          : <dynamic>[];
      historial.add({
        'estado': 'cancelado',
        'anterior_estado': data['estado'] ?? estadoActual,
        'fecha': FieldValue.serverTimestamp(),
        'usuario_id': 'admin',
        'usuario_nombre': 'Admin',
        'observaciones': (motivo == null || motivo.trim().isEmpty)
            ? 'Cancelado desde el panel admin'
            : motivo.trim(),
      });
      tx.update(docRef, {
        'estado': 'cancelado',
        'fecha_actualizacion': FieldValue.serverTimestamp(),
        'historial': historial,
      });
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Pedido cancelado correctamente.',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _dialogoCancelar(Map<String, dynamic> pedido, String id) async {
    final ctrl = TextEditingController();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Cancelar pedido',
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '¿Cancelar la orden de ${pedido['cliente_nombre'] ?? 'este cliente'}?',
              style: GoogleFonts.dmSans(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 2,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Motivo (ej: pedido duplicado)...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancelar pedido'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    try {
      await _cancelarPedido(id, motivo: ctrl.text.trim());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // =======================================================================
  // MODAL DE DETALLES
  // =======================================================================
  void _mostrarDetallesPedido(Map<String, dynamic> pedido, String idDoc) {
    final esDelivery = _esDelivery(pedido);
    final items = (pedido['items'] is List)
        ? List<dynamic>.from(pedido['items'] as List)
        : (pedido['productos'] is List
            ? List<dynamic>.from(pedido['productos'] as List)
            : <dynamic>[]);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.88,
        padding: const EdgeInsets.only(top: 25, left: 20, right: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pedido['codigo']?.toString() ?? '#$idDoc',
                      style: GoogleFonts.philosopher(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _colorEstado(_estado(pedido)).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _labelEstado(_estado(pedido)),
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _colorEstado(_estado(pedido)),
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Bs. ${_bs(pedido['total_final_bs'] ?? pedido['total_bs'])}',
                  style: GoogleFonts.dmSans(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detalleLinea(
                      'Cliente',
                      '${pedido['cliente_nombre'] ?? 'Sin nombre'} (C.I: ${pedido['cliente_cedula'] ?? '-'})',
                    ),
                    _detalleLinea(
                      'Tipo',
                      esDelivery ? 'Delivery 🛵' : 'Apartado 🛒',
                    ),
                    _detalleLinea(
                      'Sede',
                      pedido['sede']?.toString() ?? '-',
                    ),
                    _detalleLinea(
                      'Atendido por',
                      (pedido['socio_nombre'] ?? pedido['operador_nombre'] ?? '-')
                          .toString(),
                    ),
                    if (esDelivery) ...[
                      _detalleLinea(
                        'Dirección',
                        (pedido['cliente_direccion'] ?? '-').toString(),
                      ),
                      if ((pedido['cliente_celular'] ?? '').toString().isNotEmpty)
                        _detalleLinea(
                          'Celular',
                          pedido['cliente_celular'].toString(),
                        ),
                      _detalleLinea(
                        'Zona',
                        (pedido['cliente_zona'] ?? pedido['zona_delivery'] ?? '-')
                            .toString(),
                      ),
                      Builder(
                        builder: (_) {
                          final ubic = (pedido['cliente_ubicacion'] ??
                                  pedido['ubicacion_link'] ??
                                  '')
                              .toString()
                              .trim();
                          if (ubic.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: InkWell(
                              onTap: () {
                                final uri = ubic.startsWith('http')
                                    ? Uri.parse(ubic)
                                    : Uri.parse(
                                        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(ubic)}',
                                      );
                                launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              },
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: Colors.blueAccent,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Ver ubicación en Google Maps',
                                    style: GoogleFonts.dmSans(
                                      color: Colors.blueAccent,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Productos (${items.length})',
                      style: GoogleFonts.philosopher(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...items.map((prod) {
                      final nombre = prod is Map
                          ? prod['nombre']?.toString() ?? ''
                          : '';
                      final cant = prod is Map
                          ? (prod['cantidad'] ?? 0).toString()
                          : '';
                      final precio = prod is Map
                          ? ((prod['precio_bs'] ?? 0) as num).toDouble()
                          : 0.0;
                      final cantNum = prod is Map
                          ? ((prod['cantidad'] ?? 0) as num).toDouble()
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${cant}x',
                                style: GoogleFonts.dmSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nombre,
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Bs. ${(precio * cantNum).toStringAsFixed(2)}',
                                    style: GoogleFonts.dmSans(
                                      color: Colors.grey.shade600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    const Divider(height: 28),
                    _detalleLinea(
                      'Subtotal',
                      'Bs. ${_bs(pedido['subtotal_bs'] ?? pedido['total_bs'])}',
                    ),
                    if (esDelivery &&
                        (pedido['delivery_costo_usd'] != null ||
                            pedido['costo_delivery_usd'] != null))
                      _detalleLinea(
                        'Flete Delivery',
                        '\$${_bs(pedido['delivery_costo_usd'] ?? pedido['costo_delivery_usd'])}',
                      ),
                    if (esDelivery && ((pedido['cargo_bultos_usd'] ?? 0) as num) > 0)
                      _detalleLinea(
                        'Cargo por bultos (${pedido['total_bultos'] ?? 0})',
                        '\$${_bs(pedido['cargo_bultos_usd'])}',
                      ),
                    _detalleLinea(
                      'Total final',
                      'Bs. ${_bs(pedido['total_final_bs'] ?? pedido['total_bs'])}',
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  if (_cancelable(pedido))
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () => _dialogoCancelar(pedido, idDoc),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.cancel_outlined),
                        label: Text(
                          'CANCELAR PEDIDO',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade200,
                        foregroundColor: const Color(0xFF0F172A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'CERRAR DETALLES',
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.bold,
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

  Widget _detalleLinea(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 130,
              child: Text(
                '$label:',
                style: GoogleFonts.dmSans(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: GoogleFonts.dmSans(
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  // =======================================================================
  // TARJETA DE PEDIDO
  // =======================================================================
  Widget _construirTarjetaPedido(Map<String, dynamic> pedido, String idDoc) {
    final esDelivery = _esDelivery(pedido);
    final estado = _estado(pedido);
    final color = _colorEstado(estado);
    final colorP = esDelivery ? _colorDelivery : _colorCaja;
    final items = pedido['items'] is List
        ? (pedido['items'] as List).length
        : (pedido['productos'] is List ? (pedido['productos'] as List).length : 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorP.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      esDelivery
                          ? Icons.motorcycle_rounded
                          : Icons.storefront_rounded,
                      color: colorP,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pedido['codigo']?.toString() ??
                            '#${idDoc.substring(idDoc.length - 6).toUpperCase()}',
                        style: GoogleFonts.philosopher(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        _fecha(pedido),
                        style: GoogleFonts.dmSans(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _labelEstado(estado),
                  style: GoogleFonts.dmSans(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pedido['cliente_nombre'] ?? 'Sin Nombre',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '$items producto(s) · '
                      '${esDelivery ? 'Delivery' : 'Apartado'}',
                      style: GoogleFonts.dmSans(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Bs. ${_bs(pedido['total_final_bs'] ?? pedido['total_bs'])}',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.bold,
                  color: colorP,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _mostrarDetallesPedido(pedido, idDoc),
                  child: Text(
                    'Ver Detalles',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              if (_cancelable(pedido)) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _dialogoCancelar(pedido, idDoc),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: Text(
                      'Cancelar',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // =======================================================================
  // PANTALLA PRINCIPAL (TABS)
  // =======================================================================
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
          title: Text(
            'Gestión de Pedidos',
            style: GoogleFonts.philosopher(
              color: const Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
              fontSize: 24,
            ),
          ),
          bottom: TabBar(
            indicatorColor: const Color(0xFF0F172A),
            indicatorWeight: 3,
            labelColor: const Color(0xFF0F172A),
            unselectedLabelColor: Colors.grey.shade400,
            labelStyle: GoogleFonts.dmSans(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'Nuevos 🟡'),
              Tab(text: 'En Proceso 🔵'),
              Tab(text: 'Historial 🟢'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('pedidos')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: _colorCaja),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudieron cargar los pedidos.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(color: Colors.redAccent),
                  ),
                ),
              );
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 80,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'No hay pedidos registrados.',
                      style: GoogleFonts.dmSans(
                        color: Colors.grey.shade600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            }

            final todos = snapshot.data!.docs
                .map((d) {
                  final data = Map<String, dynamic>.from(d.data());
                  data['id'] = d.id;
                  return data;
                })
                .toList()
              ..sort((a, b) {
                dynamic fa = a['fecha_creacion'] ?? a['fecha'];
                dynamic fb = b['fecha_creacion'] ?? b['fecha'];
                DateTime da = fa is Timestamp
                    ? fa.toDate()
                    : DateTime(2000);
                DateTime db = fb is Timestamp
                    ? fb.toDate()
                    : DateTime(2000);
                return db.compareTo(da);
              });

            bool enNuevos(Map<String, dynamic> d) {
              final e = _estado(d);
              return e == 'pagoPendiente' || e == 'pagoEnVerificacion';
            }

            bool enProceso(Map<String, dynamic> d) {
              final e = _estado(d);
              return e == 'pagoConfirmado' ||
                  e == 'preparando' ||
                  e == 'preparado' ||
                  e == 'procesadoEnCaja' ||
                  e == 'listoParaRetiro' ||
                  e == 'asignadoADelivery' ||
                  e == 'enRuta' ||
                  e == 'llegoAlDestino';
            }

            bool enHistorial(Map<String, dynamic> d) {
              final e = _estado(d);
              return e == 'entregado' ||
                  e == 'finalizado' ||
                  e == 'cancelado' ||
                  e == 'pagoRechazado';
            }

            final nuevos = todos.where(enNuevos).toList();
            final proceso = todos.where(enProceso).toList();
            final historial = todos.where(enHistorial).toList();

            Widget lista(List<Map<String, dynamic>> pedidos, String vacio) {
              if (pedidos.isEmpty) {
                return Center(
                  child: Text(
                    vacio,
                    style: GoogleFonts.dmSans(color: Colors.grey),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                physics: const BouncingScrollPhysics(),
                itemCount: pedidos.length,
                itemBuilder: (c, i) => _construirTarjetaPedido(
                  pedidos[i],
                  pedidos[i]['id']?.toString() ?? '',
                ),
              );
            }

            return TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                lista(nuevos, 'Sin pedidos nuevos.'),
                lista(proceso, 'Sin pedidos en proceso.'),
                lista(historial, 'Historial vacío.'),
              ],
            );
          },
        ),
      ),
    );
  }
}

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
  // LÓGICA DE ESTADOS Y FLUJO DE TRABAJO
  // =======================================================================
  Future<void> _cambiarEstadoPedido(String idPedido, String nuevoEstado) async {
    await FirebaseFirestore.instance.collection('pedidos').doc(idPedido).update(
      {'estado': nuevoEstado},
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Pedido actualizado a: $nuevoEstado',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF0F172A),
        ),
      );
    }
  }

  // =======================================================================
  // MODAL PARA VER LOS DETALLES EXACTOS DE LA COMPRA
  // =======================================================================
  void _mostrarDetallesPedido(
    Map<String, dynamic> pedido,
    String idPedidoCorto,
  ) {
    List<dynamic> productos = pedido['productos'] ?? [];
    bool esDelivery = pedido['tipo'] == 'Delivery';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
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
            const SizedBox(height: 25),

            // CABECERA DEL MODAL
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Orden #$idPedidoCorto',
                      style: GoogleFonts.philosopher(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: esDelivery
                            ? _colorDelivery.withOpacity(0.1)
                            : _colorCaja.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        pedido['tipo'],
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: esDelivery ? _colorDelivery : _colorCaja,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Total Pagado',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Text(
                      'Bs. ${(pedido['total_final_bs'] ?? pedido['total_bs']).toStringAsFixed(2)}',
                      style: GoogleFonts.dmSans(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 30),

            // DATOS DEL CLIENTE Y OPERADOR
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Datos del Cliente:',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${pedido['cliente_nombre']} (C.I: ${pedido['cliente_cedula']})',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (esDelivery) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Dirección:',
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${pedido['cliente_direccion']}',
                        style: GoogleFonts.dmSans(fontSize: 14),
                      ),
                      if ((pedido['cliente_celular'] ?? '')
                          .toString()
                          .isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Cel: ${pedido['cliente_celular']}',
                            style: GoogleFonts.dmSans(fontSize: 14),
                          ),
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
                            padding: const EdgeInsets.only(top: 10),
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
                                    'Ver GPS en Google Maps',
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
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.support_agent_rounded,
                            size: 18,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Atendido por: ${pedido['operador_nombre']}',
                            style: GoogleFonts.dmSans(
                              color: Colors.grey.shade800,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),

                    // LISTA DE PRODUCTOS A EMPACAR
                    Text(
                      'Productos a Empacar:',
                      style: GoogleFonts.philosopher(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...productos.map((prod) {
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
                                '${prod['cantidad']}x',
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
                                    prod['nombre'],
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    'Bs. ${(prod['precio_bs'] * prod['cantidad']).toStringAsFixed(2)}',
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

                    const Divider(height: 30),
                    // RESUMEN DE COBROS
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Subtotal Mercado:',
                          style: GoogleFonts.dmSans(
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          'Bs. ${(pedido['subtotal_bs'] ?? pedido['total_bs']).toStringAsFixed(2)}',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (esDelivery && pedido['costo_delivery_usd'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Flete Delivery (${pedido['zona_delivery']}):',
                              style: GoogleFonts.dmSans(
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '+ \$${(pedido['costo_delivery_usd'] as num).toStringAsFixed(2)}',
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.bold,
                                color: _colorDelivery,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),

            // BOTÓN DE CERRAR MODAL
            SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade200,
                    foregroundColor: const Color(0xFF0F172A),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'CERRAR DETALLES',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =======================================================================
  // RENDERIZADO DE LAS TARJETAS DE PEDIDO
  // =======================================================================
  Widget _construirTarjetaPedido(Map<String, dynamic> pedido, String idDoc) {
    String idCorto = idDoc.substring(idDoc.length - 6).toUpperCase();
    bool esDelivery = pedido['tipo'] == 'Delivery';
    Color colorP = esDelivery ? _colorDelivery : _colorCaja;
    String estadoActual = pedido['estado'] ?? 'en_espera';

    // Formatear Fecha (Sencillo)
    String fechaStr = "Reciente";
    if (pedido['fecha'] != null) {
      DateTime dt = (pedido['fecha'] as Timestamp).toDate();
      fechaStr =
          "${dt.day}/${dt.month}/${dt.year} - ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    }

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
          // CABECERA TARJETA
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
                  Text(
                    '#$idCorto',
                    style: GoogleFonts.philosopher(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Text(
                fechaStr,
                style: GoogleFonts.dmSans(
                  color: Colors.grey.shade500,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          // INFO CLIENTE Y TOTAL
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
                      esDelivery
                          ? 'Delivery a: ${pedido['zona_delivery'] ?? 'Zona'}'
                          : 'Retiro en Tienda',
                      style: GoogleFonts.dmSans(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Total',
                    style: GoogleFonts.dmSans(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    'Bs. ${(pedido['total_final_bs'] ?? pedido['total_bs']).toStringAsFixed(2)}',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.bold,
                      color: colorP,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(height: 1),
          ),

          // BOTONERA DE ACCIÓN DEPENDIENDO DEL ESTADO
          Row(
            children: [
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _mostrarDetallesPedido(pedido, idCorto),
                  child: Text(
                    'Ver Detalles',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // LOGICA CONDICIONAL DE BOTONES
              if (estadoActual == 'en_espera') ...[
                Expanded(
                  flex: 1,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorP,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _cambiarEstadoPedido(
                      idDoc,
                      esDelivery ? 'en_camino' : 'listo_retiro',
                    ),
                    child: Text(
                      esDelivery ? 'ENVIAR 🛵' : 'LISTO 🛒',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ] else if (estadoActual == 'en_camino' ||
                  estadoActual == 'listo_retiro') ...[
                Expanded(
                  flex: 1,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => _cambiarEstadoPedido(idDoc, 'entregado'),
                    child: Text(
                      'ENTREGAR ✅',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ] else if (estadoActual == 'entregado') ...[
                Expanded(
                  flex: 1,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Completado',
                      style: GoogleFonts.dmSans(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Botón de Cancelar (Solo visible si no está entregado)
          if (estadoActual != 'entregado' && estadoActual != 'cancelado')
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: InkWell(
                  onTap: () => _cambiarEstadoPedido(idDoc, 'cancelado'),
                  child: Text(
                    'Cancelar Orden',
                    style: GoogleFonts.dmSans(
                      color: Colors.redAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            )
          else if (estadoActual == 'cancelado')
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Orden Cancelada',
                  style: GoogleFonts.dmSans(
                    color: Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =======================================================================
  // 📱 ESTRUCTURA DE LA PANTALLA PRINCIPAL (TABS)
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
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('pedidos')
              .orderBy('fecha', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return Center(
                child: CircularProgressIndicator(color: _colorCaja),
              );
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

            final todosLosPedidos = snapshot.data!.docs;
            final pendientes = todosLosPedidos
                .where(
                  (d) =>
                      (d.data() as Map<String, dynamic>)['estado'] ==
                      'en_espera',
                )
                .toList();
            final enProceso = todosLosPedidos.where((d) {
              var e = (d.data() as Map<String, dynamic>)['estado'];
              return e == 'listo_retiro' || e == 'en_camino';
            }).toList();
            final historial = todosLosPedidos.where((d) {
              var e = (d.data() as Map<String, dynamic>)['estado'];
              return e == 'entregado' || e == 'cancelado';
            }).toList();

            return TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                // TAB 1: PENDIENTES
                pendientes.isEmpty
                    ? Center(
                        child: Text(
                          'Sin pedidos nuevos.',
                          style: GoogleFonts.dmSans(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: pendientes.length,
                        itemBuilder: (c, i) => _construirTarjetaPedido(
                          pendientes[i].data() as Map<String, dynamic>,
                          pendientes[i].id,
                        ),
                      ),

                // TAB 2: EN PROCESO
                enProceso.isEmpty
                    ? Center(
                        child: Text(
                          'Sin pedidos en tránsito o por retirar.',
                          style: GoogleFonts.dmSans(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: enProceso.length,
                        itemBuilder: (c, i) => _construirTarjetaPedido(
                          enProceso[i].data() as Map<String, dynamic>,
                          enProceso[i].id,
                        ),
                      ),

                // TAB 3: HISTORIAL
                historial.isEmpty
                    ? Center(
                        child: Text(
                          'Historial vacío.',
                          style: GoogleFonts.dmSans(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: historial.length,
                        itemBuilder: (c, i) => _construirTarjetaPedido(
                          historial[i].data() as Map<String, dynamic>,
                          historial[i].id,
                        ),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}

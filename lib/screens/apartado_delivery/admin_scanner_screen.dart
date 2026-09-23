import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminScannerScreen extends StatefulWidget {
  const AdminScannerScreen({super.key});

  @override
  State<AdminScannerScreen> createState() => _AdminScannerScreenState();
}

class _AdminScannerScreenState extends State<AdminScannerScreen> {
  // CONTROLADORES PARA EL LECTOR FÍSICO (PISTOLA QR)
  final FocusNode _focusNode = FocusNode();
  final TextEditingController _scanController = TextEditingController();

  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _scanController.dispose();
    super.dispose();
  }

  // =======================================================================
  // CEREBRO DEL ESCÁNER FÍSICO
  // =======================================================================
  void _onDetectRawData(String rawData) async {
    if (_procesando || rawData.trim().isEmpty) return;

    setState(() => _procesando = true);

    try {
      var decoded = json.decode(rawData.trim());

      // CASO 1: QR DE CANASTA LIBRE
      if (decoded is List) {
        await _mostrarFacturaCajaFisica(decoded);
      }
      // CASO 2: QR DE SEGURIDAD (Es una orden de Apartado o Delivery procesada)
      else if (decoded is Map<String, dynamic> &&
          decoded.containsKey('orden')) {
        await _verificarOrdenSeguridad(decoded);
      } else {
        _mostrarError('Código QR no pertenece al ecosistema MIBOJO.');
      }
    } catch (e) {
      _mostrarError('Código QR inválido o formato no reconocido.');
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.redAccent,
      ),
    );

    _scanController.clear();
    _focusNode.requestFocus();
    setState(() => _procesando = false);
  }

  void _reiniciarEscaner() {
    _scanController.clear();
    _focusNode.requestFocus();
    setState(() => _procesando = false);
  }

  // =======================================================================
  // MODAL 1: FACTURACIÓN EN CAJA FÍSICA
  // =======================================================================
  Future<void> _mostrarFacturaCajaFisica(List<dynamic> itemsQR) async {
    List<Map<String, dynamic>> listaFactura = [];
    double totalBs = 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

    for (var item in itemsQR) {
      String id = item['id'];
      double cant = (item['c'] as num).toDouble();

      var doc = await FirebaseFirestore.instance
          .collection('productos')
          .doc(id)
          .get();
      if (doc.exists) {
        var p = doc.data()!;
        double precio = (p['precio'] as num).toDouble();
        listaFactura.add({
          'nombre': p['nombre'],
          'unidad': p['unidad'],
          'cantidad': cant,
          'precio_unitario': precio,
          'subtotal': precio * cant,
        });
        totalBs += (precio * cant);
      }
    }

    if (mounted) Navigator.pop(context); // Cierra el loading

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: const EdgeInsets.all(25),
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
            Row(
              children: [
                const Icon(
                  Icons.point_of_sale_rounded,
                  color: Color(0xFF2E7D32),
                  size: 30,
                ),
                const SizedBox(width: 10),
                Text(
                  'Facturación en Caja',
                  style: GoogleFonts.philosopher(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            Text(
              'Dicta estos productos al sistema fiscal.',
              style: GoogleFonts.dmSans(color: Colors.grey.shade600),
            ),
            const Divider(height: 30),

            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: listaFactura.length,
                itemBuilder: (c, i) {
                  var item = listaFactura[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${item['cantidad']}x',
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['nombre'],
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                'Bs. ${item['precio_unitario'].toStringAsFixed(2)} c/u',
                                style: GoogleFonts.dmSans(
                                  color: Colors.grey.shade500,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Bs. ${item['subtotal'].toStringAsFixed(2)}',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E7D32),
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const Divider(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL A COBRAR:',
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  'Bs. ${totalBs.toStringAsFixed(2)}',
                  style: GoogleFonts.philosopher(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'CERRAR Y SEGUIR ESCANEANDO',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    _reiniciarEscaner();
  }

  // =======================================================================
  // 🔐 MODAL 2: VERIFICACIÓN DE SEGURIDAD (Apartado / Delivery)
  // =======================================================================
  Future<void> _verificarOrdenSeguridad(Map<String, dynamic> datosQR) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

    String idOrden = datosQR['orden'];
    var doc = await FirebaseFirestore.instance
        .collection('pedidos')
        .doc(idOrden)
        .get();

    if (mounted) Navigator.pop(context); // Cierra loading

    if (!doc.exists) {
      _mostrarError('Esta orden no existe en la base de datos.');
      return;
    }

    var pedido = doc.data()!;
    String estado = pedido['estado'];
    bool esSeguro = datosQR['cedula'] == pedido['cliente_cedula'];

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          top: 25,
          left: 25,
          right: 25,
          bottom: MediaQuery.of(context).viewInsets.bottom + 25,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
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

            // LÓGICA VISUAL SEGÚN EL ESTADO
            if (!esSeguro) ...[
              const Icon(
                Icons.gpp_bad_rounded,
                color: Colors.redAccent,
                size: 80,
              ),
              Text(
                'ALERTA DE SEGURIDAD',
                style: GoogleFonts.philosopher(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.redAccent,
                ),
              ),
              Text(
                'El QR no coincide con la cédula registrada en la orden.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(),
              ),
            ] else if (estado == 'en_espera') ...[
              const Icon(
                Icons.hourglass_empty_rounded,
                color: Colors.orange,
                size: 80,
              ),
              Text(
                'Orden No Procesada',
                style: GoogleFonts.philosopher(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              Text(
                'Aún no has verificado el pago de esta orden en el panel de Gestión de Pedidos.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(),
              ),
            ] else if (estado == 'entregado') ...[
              const Icon(Icons.done_all_rounded, color: Colors.grey, size: 80),
              Text(
                'Orden Ya Entregada',
                style: GoogleFonts.philosopher(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              Text(
                'Este código ya fue utilizado anteriormente.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(),
              ),
            ] else ...[
              // ESTADO CORRECTO: LISTO PARA ENTREGAR
              const Icon(
                Icons.verified_user_rounded,
                color: Color(0xFF2E7D32),
                size: 80,
              ),
              Text(
                'Cliente Verificado',
                style: GoogleFonts.philosopher(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2E7D32),
                ),
              ),
              Text(
                'Puedes proceder a entregar la mercancía.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(),
              ),
            ],

            const Divider(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cliente:', style: GoogleFonts.dmSans(color: Colors.grey)),
                Text(
                  '${pedido['cliente_nombre']}',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cédula:', style: GoogleFonts.dmSans(color: Colors.grey)),
                Text(
                  '${pedido['cliente_cedula']}',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Tipo:', style: GoogleFonts.dmSans(color: Colors.grey)),
                Text(
                  '${pedido['tipo']}',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Orden:',
                  style: GoogleFonts.dmSans(color: Colors.grey),
                ),
                Text(
                  'Bs. ${(pedido['total_final_bs'] ?? pedido['total_bs']).toStringAsFixed(2)}',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // BOTÓN DE ACCIÓN
            if (esSeguro && (estado == 'en_camino' || estado == 'listo_retiro'))
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    'MARCAR COMO ENTREGADO',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('pedidos')
                        .doc(idOrden)
                        .update({'estado': 'entregado'});
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ Mercancía entregada con éxito.'),
                          backgroundColor: Color(0xFF2E7D32),
                        ),
                      );
                    }
                  },
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 55,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'CERRAR VENTANA',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    _reiniciarEscaner();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020617), // Fondo ultra oscuro
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          'Punto de Venta',
          style: GoogleFonts.philosopher(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => _focusNode.requestFocus(),
        child: Stack(
          children: [
            Opacity(
              opacity: 0.0,
              child: TextField(
                focusNode: _focusNode,
                controller: _scanController,
                autofocus: true,
                onSubmitted: (value) => _onDetectRawData(value),
              ),
            ),

            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _procesando
                        ? Icons.hourglass_top_rounded
                        : Icons.qr_code_scanner_rounded,
                    color: _procesando ? Colors.orange : Colors.greenAccent,
                    size: 120,
                  ),
                  const SizedBox(height: 30),
                  Text(
                    _procesando ? 'Procesando código...' : 'LECTOR ACTIVO',
                    style: GoogleFonts.philosopher(
                      color: _procesando ? Colors.orange : Colors.greenAccent,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Apunta la pistola lectora al código QR del cliente.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 50),

                  // Botón manual de reseteo por si el foco se pierde
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: _reiniciarEscaner,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      'Reiniciar Lector',
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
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
}

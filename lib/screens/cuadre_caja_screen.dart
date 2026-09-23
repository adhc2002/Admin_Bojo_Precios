import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CuadreCajaScreen extends StatefulWidget {
  const CuadreCajaScreen({super.key});

  @override
  State<CuadreCajaScreen> createState() => _CuadreCajaScreenState();
}

class _CuadreCajaScreenState extends State<CuadreCajaScreen> {
  final _db = FirebaseFirestore.instance;
  String _filtroEstado = 'todos';
  String _busqueda = '';
  bool _cargando = true;
  
  List<Map<String, dynamic>> _cajas = [];
  List<Map<String, dynamic>> _cajasFiltradas = [];

  @override
  void initState() {
    super.initState();
    _cargarCajas();
  }

  Future<void> _cargarCajas() async {
    setState(() => _cargando = true);
    try {
      final snap = await _db.collection('cajas_abiertas')
          .orderBy('fecha_apertura', descending: true)
          .limit(100)
          .get();

      _cajas = snap.docs.map((d) {
        final data = d.data();
        data['id'] = d.id;
        return data;
      }).toList();

      _aplicarFiltros();
    } catch (e) {
      debugPrint('Error cargando cajas: $e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _aplicarFiltros() {
    _cajasFiltradas = _cajas.where((c) {
      final estado = c['estado'] ?? '';
      final socio = (c['socio_nombre'] ?? '').toLowerCase();
      final sede = (c['sede'] ?? '').toLowerCase();
      
      bool pasaEstado = _filtroEstado == 'todos' || estado == _filtroEstado;
      bool pasaBusqueda = _busqueda.isEmpty || 
          socio.contains(_busqueda.toLowerCase()) ||
          sede.contains(_busqueda.toLowerCase());
      
      return pasaEstado && pasaBusqueda;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1121),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFCA8A04).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFCA8A04), size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Cuadre de Caja',
              style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: EdgeInsets.all(isDesktop ? 25.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFiltros(),
            const SizedBox(height: 20),
            
            _buildResumen(),
            const SizedBox(height: 20),
            
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFCA8A04)))
                  : _cajasFiltradas.isEmpty
                      ? _buildEmptyState()
                      : _buildListaCajas(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltros() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151E32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_list_rounded, color: Colors.white.withValues(alpha: 0.7), size: 18),
              const SizedBox(width: 8),
              Text(
                'FILTROS',
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    _buildFilterChip('Todos', 'todos'),
                    _buildFilterChip('Abiertas', 'abierta'),
                    _buildFilterChip('Cerradas', 'cerrada'),
                  ],
                ),
              ),
              SizedBox(
                width: 250,
                height: 40,
                child: TextField(
                  onChanged: (v) {
                    setState(() {
                      _busqueda = v;
                      _aplicarFiltros();
                    });
                  },
                  style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Buscar por socio o sede...',
                    hintStyle: GoogleFonts.dmSans(color: Colors.white30, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.white30, size: 18),
                    filled: true,
                    fillColor: const Color(0xFF0B1121),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.white10),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.white10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final selected = _filtroEstado == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _filtroEstado = value;
          _aplicarFiltros();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFCA8A04).withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFFCA8A04) : Colors.white10,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFFCA8A04) : Colors.white54,
          ),
        ),
      ),
    );
  }

  Widget _buildResumen() {
    int abiertas = _cajas.where((c) => c['estado'] == 'abierta').length;
    int cerradas = _cajas.where((c) => c['estado'] == 'cerrada').length;
    double totalVentasHoy = 0;
    
    final hoy = DateTime.now();
    for (final c in _cajas) {
      final fecha = (c['fecha_apertura'] as Timestamp?)?.toDate();
      if (fecha != null && 
          fecha.year == hoy.year && 
          fecha.month == hoy.month && 
          fecha.day == hoy.day) {
        totalVentasHoy += (c['total_ventas_bs'] ?? 0).toDouble();
      }
    }

    return Row(
      children: [
        _buildResumenCard('Abiertas', '$abiertas', Icons.lock_open_rounded, const Color(0xFF10B981)),
        const SizedBox(width: 12),
        _buildResumenCard('Cerradas Hoy', '$cerradas', Icons.lock_rounded, Colors.white54),
        const SizedBox(width: 12),
        _buildResumenCard('Ventas Hoy', 'Bs. ${totalVentasHoy.toStringAsFixed(2)}', Icons.attach_money_rounded, const Color(0xFFCA8A04)),
      ],
    );
  }

  Widget _buildResumenCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: GoogleFonts.firaCode(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
                Text(label, style: GoogleFonts.dmSans(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_balance_wallet_outlined, color: Colors.white.withValues(alpha: 0.2), size: 60),
          const SizedBox(height: 16),
          Text('No hay cajas registradas', style: GoogleFonts.dmSans(color: Colors.white54, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildListaCajas() {
    return ListView.builder(
      itemCount: _cajasFiltradas.length,
      itemBuilder: (context, index) => _buildCajaCard(_cajasFiltradas[index]),
    );
  }

  Widget _buildCajaCard(Map<String, dynamic> caja) {
    final estado = caja['estado'] ?? '';
    final socio = caja['socio_nombre'] ?? '';
    final sede = caja['sede'] ?? '';
    final saldoInicial = (caja['saldo_inicial_bs'] ?? 0).toDouble();
    final totalVentas = (caja['total_ventas_bs'] ?? 0).toDouble();
    final saldoReal = (caja['saldo_real_bs'] ?? 0).toDouble();
    final diferencia = (caja['diferencia_bs'] ?? 0).toDouble();
    final totalPedidos = caja['total_pedidos'] ?? 0;
    final fechaApertura = (caja['fecha_apertura'] as Timestamp?)?.toDate();
    final fechaCierre = (caja['fecha_cierre'] as Timestamp?)?.toDate();
    final observaciones = caja['observaciones_apertura'] ?? '';
    final cajaId = caja['id'] ?? '';

    final esAbierta = estado == 'abierta';
    final colorEstado = esAbierta ? const Color(0xFF10B981) : Colors.white54;
    final saldoEsperado = saldoInicial + totalVentas;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF151E32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: esAbierta ? const Color(0xFF10B981).withValues(alpha: 0.3) : Colors.white10,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorEstado.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              esAbierta ? Icons.lock_open_rounded : Icons.lock_rounded,
              color: colorEstado,
              size: 20,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      socio,
                      style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sede · ${fechaApertura != null ? DateFormat('dd/MM/yyyy HH:mm').format(fechaApertura) : ''}',
                      style: GoogleFonts.dmSans(color: Colors.white54, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      esAbierta ? 'ABIERTA' : 'CERRADA',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: colorEstado,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bs. ${totalVentas.toStringAsFixed(2)}',
                    style: GoogleFonts.firaCode(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0B1121),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildDetalleFila('Saldo Inicial', 'Bs. ${saldoInicial.toStringAsFixed(2)}'),
                  _buildDetalleFila('Total Ventas', 'Bs. ${totalVentas.toStringAsFixed(2)}', color: const Color(0xFF10B981)),
                  _buildDetalleFila('Pedidos Procesados', '$totalPedidos'),
                  _buildDetalleFila('Saldo Esperado', 'Bs. ${saldoEsperado.toStringAsFixed(2)}', bold: true),
                  if (!esAbierta) ...[
                    const Divider(color: Colors.white10, height: 20),
                    _buildDetalleFila('Saldo Real', 'Bs. ${saldoReal.toStringAsFixed(2)}'),
                    _buildDetalleFila(
                      'Diferencia',
                      'Bs. ${diferencia.toStringAsFixed(2)}',
                      color: diferencia == 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                      bold: true,
                    ),
                  ],
                  if (observaciones.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildDetalleFila('Observaciones', observaciones),
                  ],
                  if (fechaCierre != null) ...[
                    const SizedBox(height: 8),
                    _buildDetalleFila('Fecha Cierre', DateFormat('dd/MM/yyyy HH:mm').format(fechaCierre)),
                  ],
                  
                  if (esAbierta) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _cerrarCajaAdmin(cajaId, socio, saldoEsperado),
                        icon: const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                        label: Text(
                          'Cerrar Caja (Admin)',
                          style: GoogleFonts.dmSans(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 50));
  }

  Widget _buildDetalleFila(String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.dmSans(color: Colors.white54, fontSize: 12)),
          Text(
            value,
            style: GoogleFonts.firaCode(
              color: color ?? Colors.white,
              fontSize: bold ? 14 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cerrarCajaAdmin(String cajaId, String socioNombre, double saldoEsperado) async {
    final saldoCtrl = TextEditingController(text: saldoEsperado.toStringAsFixed(2));
    final obsCtrl = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151E32),
        title: Text(
          'Cerrar Caja - $socioNombre',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Saldo esperado: Bs. ${saldoEsperado.toStringAsFixed(2)}',
              style: GoogleFonts.dmSans(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: saldoCtrl,
              keyboardType: TextInputType.number,
              style: GoogleFonts.firaCode(color: Colors.white, fontSize: 18),
              decoration: InputDecoration(
                labelText: 'Saldo Real en Caja',
                labelStyle: GoogleFonts.dmSans(color: Colors.white54),
                prefixText: 'Bs. ',
                prefixStyle: GoogleFonts.firaCode(color: const Color(0xFFCA8A04)),
                filled: true,
                fillColor: const Color(0xFF0B1121),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.white10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: obsCtrl,
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 12),
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Observaciones (opcional)',
                hintStyle: GoogleFonts.dmSans(color: Colors.white30),
                filled: true,
                fillColor: const Color(0xFF0B1121),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.white10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancelar', style: GoogleFonts.dmSans(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Cerrar Caja', style: GoogleFonts.dmSans(color: Colors.white)),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final saldoReal = double.tryParse(saldoCtrl.text.replaceAll(',', '.')) ?? 0;
        final diferencia = saldoReal - saldoEsperado;

        await _db.collection('cajas_abiertas').doc(cajaId).update({
          'estado': 'cerrada',
          'fecha_cierre': FieldValue.serverTimestamp(),
          'total_ventas_bs': saldoEsperado - (await _getSaldoInicial(cajaId)),
          'saldo_real_bs': saldoReal,
          'diferencia_bs': diferencia,
          'observaciones_cierre': obsCtrl.text.isNotEmpty ? obsCtrl.text : 'Cerrado desde Admin',
          'cerrado_por': 'admin',
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Caja de $socioNombre cerrada correctamente'),
              backgroundColor: const Color(0xFF10B981),
            ),
          );
          _cargarCajas();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: const Color(0xFFEF4444)),
          );
        }
      }
    }
  }

  Future<double> _getSaldoInicial(String cajaId) async {
    final doc = await _db.collection('cajas_abiertas').doc(cajaId).get();
    return (doc.data()?['saldo_inicial_bs'] ?? 0).toDouble();
  }
}

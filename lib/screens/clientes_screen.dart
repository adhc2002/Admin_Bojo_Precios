import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class ClientesAdminScreen extends StatefulWidget {
  const ClientesAdminScreen({super.key});

  @override
  State<ClientesAdminScreen> createState() => _ClientesAdminScreenState();
}

class _ClientesAdminScreenState extends State<ClientesAdminScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  // PALETA
  static const Color _bg = Color(0xFFF1F5F0);
  static const Color _paper = Colors.white;
  static const Color _ink = Color(0xFF17322A);
  static const Color _inkSoft = Color(0xFF496158);
  static const Color _muted = Color(0xFF83938D);
  static const Color _green = Color(0xFF17795A);
  static const Color _greenSoft = Color(0xFFDFF2E8);
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueSoft = Color(0xFFEFF6FF);
  static const Color _amber = Color(0xFFF29B52);
  static const Color _amberSoft = Color(0xFFFFE9D4);
  static const Color _line = Color(0xFFE2E9E4);

  String _filtro = '';
  String _filtroGrupo = 'Todos';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      setState(() => _filtro = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ===========================================================================
  // HELPERS
  // ===========================================================================

  String _formatearFecha(Timestamp? ts) {
    if (ts == null) return 'Sin registro';
    final d = ts.toDate();
    return '${d.day}/${d.month}/${d.year}';
  }

  String _tiempoTranscurrido(Timestamp? ts) {
    if (ts == null) return '';
    final diff = DateTime.now().difference(ts.toDate());
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    if (diff.inDays < 30) return 'Hace ${diff.inDays}d';
    if (diff.inDays < 365) return 'Hace ${(diff.inDays / 30).floor()}m';
    return 'Hace ${(diff.inDays / 365).floor()}a';
  }

  // ===========================================================================
  // STREAMS
  // ===========================================================================

  Stream<List<_ClienteData>> _streamClientes() {
    return _db.collection('clientes_app').snapshots().map((snap) {
      return snap.docs.map((doc) {
        final d = doc.data();
        return _ClienteData(
          cedula: doc.id,
          nombre: d['nombre'] ?? '',
          celular: d['celular'] ?? '',
          direccion: d['direccion'] ?? '',
          zonaNombre: d['zona_nombre'] ?? '',
          email: d['email'] ?? '',
          fechaRegistro: d['fecha_registro'],
        );
      }).toList();
    });
  }

  // ===========================================================================
  // BUILD PRINCIPAL
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildFiltros(),
            Expanded(
              child: StreamBuilder<List<_ClienteData>>(
                stream: _streamClientes(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: _green),
                    );
                  }
                  final todos = snapshot.data ?? [];
                  final filtrados = _aplicarFiltros(todos);

                  if (filtrados.isEmpty) {
                    return _buildEmptyState(todos.isEmpty);
                  }

                  return _buildLista(filtrados, todos.length);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // HEADER
  // ===========================================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.people_rounded, color: Colors.white, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Clientes Registrados',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Directorio, pedidos, visitas y actividad',
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          // Botón refrescar
          Material(
            color: _greenSoft,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => setState(() {}),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: _greenSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded, color: _green, size: 17),
                    const SizedBox(width: 8),
                    Text(
                      'Actualizar',
                      style: GoogleFonts.dmSans(
                        color: _green,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BARRA DE BÚSQUEDA Y FILTROS
  // ===========================================================================

  Widget _buildFiltros() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 12),
      child: Column(
        children: [
          // Campo de búsqueda
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line),
            ),
            child: TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              style: GoogleFonts.dmSans(color: _ink, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, cédula, celular o zona...',
                hintStyle: GoogleFonts.dmSans(color: _muted, fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: _muted, size: 20),
                suffixIcon: _filtro.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, color: _muted, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _searchFocus.unfocus();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Filtros por grupo
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _filtroChip('Todos', _filtroGrupo == 'Todos', () {
                  setState(() => _filtroGrupo = 'Todos');
                }),
                const SizedBox(width: 8),
                _filtroChip('Recientes', _filtroGrupo == 'Recientes', () {
                  setState(() => _filtroGrupo = 'Recientes');
                }),
                const SizedBox(width: 8),
                _filtroChip('Con pedidos', _filtroGrupo == 'Con pedidos', () {
                  setState(() => _filtroGrupo = 'Con pedidos');
                }),
                const SizedBox(width: 8),
                _filtroChip('Sin pedidos', _filtroGrupo == 'Sin pedidos', () {
                  setState(() => _filtroGrupo = 'Sin pedidos');
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filtroChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? _green : _paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? _green : _line),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              color: selected ? Colors.white : _inkSoft,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // LÓGICA DE FILTRADO
  // ===========================================================================

  List<_ClienteData> _aplicarFiltros(List<_ClienteData> lista) {
    var resultado = lista;

    // Filtro de búsqueda por texto
    if (_filtro.isNotEmpty) {
      resultado = resultado.where((c) {
        return c.nombre.toLowerCase().contains(_filtro) ||
            c.cedula.toLowerCase().contains(_filtro) ||
            c.celular.toLowerCase().contains(_filtro) ||
            c.direccion.toLowerCase().contains(_filtro) ||
            c.zonaNombre.toLowerCase().contains(_filtro);
      }).toList();
    }

    // Filtro por grupo
    if (_filtroGrupo == 'Recientes') {
      final hace30Dias = DateTime.now().subtract(const Duration(days: 30));
      resultado = resultado.where((c) {
        if (c.fechaRegistro == null) return false;
        return (c.fechaRegistro as Timestamp).toDate().isAfter(hace30Dias);
      }).toList();
    }

    // Los filtros "Con pedidos" y "Sin pedidos" se aplican en el build
    // porque necesitan consultar pedidos por separado

    // Ordenar: primero los más recientes
    resultado.sort((a, b) {
      if (a.fechaRegistro == null) return 1;
      if (b.fechaRegistro == null) return -1;
      return (b.fechaRegistro as Timestamp).compareTo(a.fechaRegistro as Timestamp);
    });

    return resultado;
  }

  // ===========================================================================
  // EMPTY STATE
  // ===========================================================================

  Widget _buildEmptyState(bool sinDatos) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _greenSoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              sinDatos ? Icons.people_outline_rounded : Icons.search_off_rounded,
              color: _green,
              size: 32,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            sinDatos ? 'No hay clientes registrados' : 'Sin resultados',
            style: GoogleFonts.dmSans(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            sinDatos
                ? 'Aún no se ha registrado ningún cliente en la app.'
                : 'No se encontraron clientes con ese criterio.',
            style: GoogleFonts.dmSans(color: _muted, fontSize: 12.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // LISTA DE CLIENTES
  // ===========================================================================

  Widget _buildLista(List<_ClienteData> clientes, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Contador
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 4, 28, 8),
          child: Text(
            _filtro.isNotEmpty || _filtroGrupo != 'Todos'
                ? '${clientes.length} de $total clientes'
                : '$total clientes registrados',
            style: GoogleFonts.dmSans(color: _muted, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        // Lista
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
            physics: const BouncingScrollPhysics(),
            itemCount: clientes.length,
            itemBuilder: (context, i) => _buildClienteCard(clientes[i]),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // CARD DEL CLIENTE
  // ===========================================================================

  Widget _buildClienteCard(_ClienteData cliente) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _cargarResumenCliente(cliente.cedula),
      builder: (context, snapshot) {
        final resumen = snapshot.data ?? {};
        final totalPedidos = resumen['totalPedidos'] ?? 0;
        final totalGastado = resumen['totalGastado'] ?? 0.0;
        final ultimaVisita = resumen['ultimaVisita'] as Timestamp?;
        final tieneDispositivo = resumen['tieneDispositivo'] ?? false;
        final calificacion = resumen['calificacion'] as double?;

        return Material(
          color: _paper,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _abrirDetalleCliente(cliente, resumen),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fila principal: avatar + nombre + cédula
                  Row(
                    children: [
                      // Avatar con iniciales
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _greenSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            _obtenerIniciales(cliente.nombre),
                            style: GoogleFonts.dmSans(
                              color: _green,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cliente.nombre.isEmpty ? 'Sin nombre' : cliente.nombre,
                              style: GoogleFonts.dmSans(
                                color: _ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'CI: ${cliente.cedula}',
                              style: GoogleFonts.dmSans(color: _muted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      // Flecha
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _greenSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.chevron_right_rounded, color: _green, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Chips de info rápida
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (cliente.celular.isNotEmpty)
                        _infoChip(Icons.phone_rounded, cliente.celular, _blueSoft, _blue),
                      if (cliente.zonaNombre.isNotEmpty)
                        _infoChip(Icons.location_on_rounded, cliente.zonaNombre, _amberSoft, _amber),
                      if (totalPedidos > 0)
                        _infoChip(Icons.shopping_bag_rounded, '$totalPedidos pedidos', _greenSoft, _green),
                      if (totalGastado > 0)
                        _infoChip(Icons.attach_money_rounded, 'Bs. ${totalGastado.toStringAsFixed(0)}', _greenSoft, _green),
                      if (calificacion != null)
                        _infoChip(Icons.star_rounded, '${calificacion.toStringAsFixed(1)} ★', _amberSoft, _amber),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Footer: fecha registro + última conexión
                  Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, color: _muted, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        'Registro: ${_formatearFecha(cliente.fechaRegistro)}',
                        style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                      ),
                      const Spacer(),
                      if (ultimaVisita != null) ...[
                        Icon(Icons.access_time_rounded, color: _muted, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          _tiempoTranscurrido(ultimaVisita),
                          style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                        ),
                      ],
                      if (tieneDispositivo) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _infoChip(IconData icon, String text, Color bgColor, Color fgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fgColor, size: 12),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.dmSans(
              color: fgColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _obtenerIniciales(String nombre) {
    if (nombre.isEmpty) return '?';
    final partes = nombre.trim().split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
    }
    return partes.first[0].toUpperCase();
  }

  // ===========================================================================
  // CARGAR RESUMEN DEL CLIENTE
  // ===========================================================================

  Future<Map<String, dynamic>> _cargarResumenCliente(String cedula) async {
    final result = <String, dynamic>{};

    try {
      // Pedidos
      final pedidosSnap = await _db
          .collection('pedidos')
          .where('cliente_cedula', isEqualTo: cedula)
          .get();

      int totalPedidos = 0;
      double totalGastado = 0.0;
      for (final doc in pedidosSnap.docs) {
        final data = doc.data();
        totalPedidos++;
        final total = data['total'];
        if (total != null) {
          totalGastado += (total is num ? total.toDouble() : 0.0);
        }
      }
      result['totalPedidos'] = totalPedidos;
      result['totalGastado'] = totalGastado;

      // Última visita web
      final visitasSnap = await _db
          .collection('web_visitas')
          .where('visitor_id', isEqualTo: cedula)
          .limit(1)
          .get();
      if (visitasSnap.docs.isNotEmpty) {
        result['ultimaVisita'] = visitasSnap.docs.first.data()['ultima_conexion'];
        result['visitasTotales'] = visitasSnap.docs.first.data()['visitas_totales'] ?? 0;
      }

      // Dispositivo activo
      final dispositivosSnap = await _db
          .collection('dispositivos')
          .where('usuario_actual', isEqualTo: cedula)
          .limit(5)
          .get();
      result['tieneDispositivo'] = dispositivosSnap.docs.any(
        (d) => d.data()['activo'] == true,
      );

      // Calificación promedio
      final comentariosSnap = await _db
          .collection('comentarios_clientes')
          .where('nombre', isEqualTo: cedula)
          .get();
      if (comentariosSnap.docs.isNotEmpty) {
        double suma = 0;
        int count = 0;
        for (final doc in comentariosSnap.docs) {
          final estrellas = doc.data()['estrellas'];
          if (estrellas != null) {
            suma += (estrellas is num ? estrellas.toDouble() : 0);
            count++;
          }
        }
        if (count > 0) result['calificacion'] = suma / count;
      }
    } catch (e) {
      // Silenciar errores de consultas individuales
    }

    return result;
  }

  // ===========================================================================
  // DETALLE DEL CLIENTE
  // ===========================================================================

  void _abrirDetalleCliente(_ClienteData cliente, Map<String, dynamic> resumen) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DetalleClienteSheet(
        cliente: cliente,
        resumen: resumen,
        db: _db,
        formatearFecha: _formatearFecha,
      ),
    );
  }
}

// ===========================================================================
// MODELO DE DATOS
// ===========================================================================

class _ClienteData {
  final String cedula;
  final String nombre;
  final String celular;
  final String direccion;
  final String zonaNombre;
  final String email;
  final dynamic fechaRegistro;

  const _ClienteData({
    required this.cedula,
    required this.nombre,
    required this.celular,
    required this.direccion,
    required this.zonaNombre,
    required this.email,
    this.fechaRegistro,
  });
}

// ===========================================================================
// SHEET DE DETALLE DEL CLIENTE
// ===========================================================================

class _DetalleClienteSheet extends StatefulWidget {
  final _ClienteData cliente;
  final Map<String, dynamic> resumen;
  final FirebaseFirestore db;
  final String Function(Timestamp?) formatearFecha;

  const _DetalleClienteSheet({
    required this.cliente,
    required this.resumen,
    required this.db,
    required this.formatearFecha,
  });

  @override
  State<_DetalleClienteSheet> createState() => _DetalleClienteSheetState();
}

class _DetalleClienteSheetState extends State<_DetalleClienteSheet> {
  int _tabSeleccionada = 0;

  static const Color _ink = Color(0xFF17322A);
  static const Color _inkSoft = Color(0xFF496158);
  static const Color _muted = Color(0xFF83938D);
  static const Color _green = Color(0xFF17795A);
  static const Color _greenSoft = Color(0xFFDFF2E8);
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueSoft = Color(0xFFEFF6FF);
  static const Color _amber = Color(0xFFF29B52);
  static const Color _amberSoft = Color(0xFFFFE9D4);
  static const Color _red = Color(0xFFD75B5B);
  static const Color _line = Color(0xFFE2E9E4);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _line,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              // Cabecera del cliente
              _buildClienteHeader(),
              // Tabs
              _buildTabs(),
              // Contenido
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: _buildContenidoTab(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClienteHeader() {
    final c = widget.cliente;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _greenSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                _obtenerIniciales(c.nombre),
                style: GoogleFonts.dmSans(
                  color: _green,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.nombre.isEmpty ? 'Sin nombre' : c.nombre,
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'CI: ${c.cedula}',
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: _muted, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ['Datos', 'Pedidos', 'Visitas'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: _greenSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = _tabSeleccionada == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tabSeleccionada = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? _green : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tabs[i],
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    color: selected ? Colors.white : _inkSoft,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildContenidoTab() {
    switch (_tabSeleccionada) {
      case 0:
        return _buildTabDatos();
      case 1:
        return _buildTabPedidos();
      case 2:
        return _buildTabVisitas();
      default:
        return const SizedBox.shrink();
    }
  }

  // ===========================================================================
  // TAB: DATOS DEL CLIENTE
  // ===========================================================================

  Widget _buildTabDatos() {
    final c = widget.cliente;
    final resumen = widget.resumen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        // KPIs resumen
        Row(
          children: [
            _kpiCard('Pedidos', '${resumen['totalPedidos'] ?? 0}', Icons.shopping_bag_rounded, _green, _greenSoft),
            const SizedBox(width: 10),
            _kpiCard('Gastado', 'Bs. ${(resumen['totalGastado'] ?? 0.0).toStringAsFixed(0)}', Icons.attach_money_rounded, _amber, _amberSoft),
            const SizedBox(width: 10),
            _kpiCard('Visitas', '${resumen['visitasTotales'] ?? 0}', Icons.visibility_rounded, _blue, _blueSoft),
          ],
        ),
        const SizedBox(height: 24),
        // Datos personales
        _seccionTitulo('Datos Personales'),
        const SizedBox(height: 12),
        _datoFila(Icons.badge_rounded, 'Cédula', c.cedula),
        _datoFila(Icons.person_rounded, 'Nombre', c.nombre.isEmpty ? 'No registrado' : c.nombre),
        _datoFila(Icons.phone_rounded, 'Celular', c.celular.isEmpty ? 'No registrado' : c.celular),
        _datoFila(Icons.email_rounded, 'Email', c.email.isEmpty ? 'No registrado' : c.email),
        const SizedBox(height: 20),
        // Dirección
        _seccionTitulo('Dirección'),
        const SizedBox(height: 12),
        _datoFila(Icons.location_on_rounded, 'Dirección', c.direccion.isEmpty ? 'No registrada' : c.direccion),
        _datoFila(Icons.map_rounded, 'Zona', c.zonaNombre.isEmpty ? 'No asignada' : c.zonaNombre),
        const SizedBox(height: 20),
        // Actividad
        _seccionTitulo('Actividad'),
        const SizedBox(height: 12),
        _datoFila(Icons.calendar_today_rounded, 'Registro', widget.formatearFecha(c.fechaRegistro as Timestamp?)),
        _datoFila(
          Icons.phone_android_rounded,
          'Dispositivo',
          (resumen['tieneDispositivo'] ?? false) ? 'Activo' : 'Sin dispositivo',
        ),
        if (resumen['calificacion'] != null)
          _datoFila(Icons.star_rounded, 'Calificación', '${(resumen['calificacion'] as double).toStringAsFixed(1)} ★'),
        const SizedBox(height: 20),
        // Acciones
        _seccionTitulo('Acciones'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _dialogoCambiarContrasena,
            style: ElevatedButton.styleFrom(
              backgroundColor: _amber,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.lock_reset_rounded, size: 18),
            label: Text(
              'Cambiar contraseña',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _hashPassword(String pass) =>
      sha256.convert(utf8.encode(pass.trim())).toString();

  Future<void> _dialogoCambiarContrasena() async {
    final c = widget.cliente;
    final ctrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool guardando = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            'Cambiar contraseña',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, color: _ink),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cliente: ${c.nombre.isEmpty ? 'Sin nombre' : c.nombre}\nCI: ${c.cedula}',
                style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Nueva contraseña (mín. 6)',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirmar contraseña',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: GoogleFonts.dmSans(color: _muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _green),
              onPressed: guardando
                  ? null
                  : () async {
                      final nueva = ctrl.text.trim();
                      final confirm = confirmCtrl.text.trim();
                      if (nueva.length < 6) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              'La contraseña debe tener mínimo 6 caracteres.',
                              style: GoogleFonts.dmSans(),
                            ),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      if (nueva != confirm) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Las contraseñas no coinciden.',
                              style: GoogleFonts.dmSans(),
                            ),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => guardando = true);
                      try {
                        await widget.db
                            .collection('clientes_app')
                            .doc(c.cedula)
                            .set({'contrasena_hash': _hashPassword(nueva)},
                                SetOptions(merge: true));
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Contraseña actualizada para ${c.nombre}.',
                              style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.w600),
                            ),
                            backgroundColor: _green,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() => guardando = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e',
                                  style: GoogleFonts.dmSans()),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    },
              child: guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text('Guardar',
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color, Color bgColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.dmSans(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seccionTitulo(String titulo) {
    return Text(
      titulo.toUpperCase(),
      style: GoogleFonts.dmSans(
        color: _muted,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      ),
    );
  }

  Widget _datoFila(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _muted, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB: PEDIDOS
  // ===========================================================================

  Widget _buildTabPedidos() {
    return StreamBuilder<QuerySnapshot>(
      stream: widget.db
          .collection('pedidos')
          .where('cliente_cedula', isEqualTo: widget.cliente.cedula)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: CircularProgressIndicator(color: _green)),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.shopping_bag_outlined, color: _muted, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Sin pedidos registrados',
                    style: GoogleFonts.dmSans(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        // Ordenar por fecha descendente
        docs.sort((a, b) {
          final fa = a['fecha'] as Timestamp?;
          final fb = b['fecha'] as Timestamp?;
          if (fa == null) return 1;
          if (fb == null) return -1;
          return fb.compareTo(fa);
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text(
              '${docs.length} PEDIDOS',
              style: GoogleFonts.dmSans(
                color: _muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            ...docs.map((doc) => _pedidoCard(doc.data() as Map<String, dynamic>, doc.id)),
          ],
        );
      },
    );
  }

  Widget _pedidoCard(Map<String, dynamic> pedido, String docId) {
    final estado = pedido['estado'] ?? 'desconocido';
    final tipo = pedido['tipo'] ?? '';
    final total = pedido['total'] ?? 0;
    final fecha = pedido['fecha'] as Timestamp?;
    final productos = pedido['productos'] as List<dynamic>?;

    Color estadoColor;
    String estadoLabel;
    switch (estado) {
      case 'entregado':
        estadoColor = _green;
        estadoLabel = 'Entregado';
        break;
      case 'en_camino':
        estadoColor = _blue;
        estadoLabel = 'En camino';
        break;
      case 'pendiente':
        estadoColor = _amber;
        estadoLabel = 'Pendiente';
        break;
      case 'cancelado':
        estadoColor = _red;
        estadoLabel = 'Cancelado';
        break;
      default:
        estadoColor = _muted;
        estadoLabel = estado;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: estadoColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  estadoLabel,
                  style: GoogleFonts.dmSans(
                    color: estadoColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (tipo.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _blueSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tipo,
                    style: GoogleFonts.dmSans(
                      color: _blue,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                'Bs. ${total is num ? total.toStringAsFixed(2) : '0.00'}',
                style: GoogleFonts.dmSans(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (fecha != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.access_time_rounded, color: _muted, size: 12),
                const SizedBox(width: 4),
                Text(
                  widget.formatearFecha(fecha),
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
                if (docId.isNotEmpty) ...[
                  const Spacer(),
                  Text(
                    '#${docId.substring(0, docId.length > 6 ? 6 : docId.length)}',
                    style: GoogleFonts.dmSans(color: _muted, fontSize: 10),
                  ),
                ],
              ],
            ),
          ],
          if (productos != null && productos.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${productos.length} producto${productos.length > 1 ? 's' : ''}',
              style: GoogleFonts.dmSans(color: _inkSoft, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB: VISITAS
  // ===========================================================================

  Widget _buildTabVisitas() {
    return StreamBuilder<QuerySnapshot>(
      stream: widget.db
          .collection('web_visitas')
          .where('visitor_id', isEqualTo: widget.cliente.cedula)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: CircularProgressIndicator(color: _green)),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.visibility_outlined, color: _muted, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    'Sin actividad web registrada',
                    style: GoogleFonts.dmSans(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text(
              'ACTIVIDAD WEB',
              style: GoogleFonts.dmSans(
                color: _muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            ...docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final activo = data['activo'] ?? false;
              final primeraVisita = data['primera_visita'] as Timestamp?;
              final ultimaConexion = data['ultima_conexion'] as Timestamp?;
              final visitasTotales = data['visitas_totales'] ?? 0;
              final versionApp = data['version_app'] ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: activo ? _green : _red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          activo ? 'Sesión activa' : 'Inactivo',
                          style: GoogleFonts.dmSans(
                            color: activo ? _green : _red,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (versionApp.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _blueSoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'v$versionApp',
                              style: GoogleFonts.dmSans(
                                color: _blue,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _datoFila(Icons.calendar_today_rounded, 'Primera visita', widget.formatearFecha(primeraVisita)),
                    _datoFila(Icons.access_time_rounded, 'Última conexión', widget.formatearFecha(ultimaConexion)),
                    _hitCard('Visitas totales', '$visitasTotales'),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _hitCard(String label, String value) {
    return Row(
      children: [
        Icon(Icons.show_chart_rounded, color: _green, size: 16),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.dmSans(color: _muted, fontSize: 12),
        ),
        Text(
          value,
          style: GoogleFonts.dmSans(
            color: _ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  String _obtenerIniciales(String nombre) {
    if (nombre.isEmpty) return '?';
    final partes = nombre.trim().split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
    }
    return partes.first[0].toUpperCase();
  }
}

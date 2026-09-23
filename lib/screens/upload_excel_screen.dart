import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/excel_service.dart';

class UploadExcelScreen extends StatefulWidget {
  const UploadExcelScreen({super.key});

  @override
  State<UploadExcelScreen> createState() => _UploadExcelScreenState();
}

class _UploadExcelScreenState extends State<UploadExcelScreen> {
  final ExcelService _excelService = ExcelService();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _modoSeleccionado = 'CATALOGO';
  String _sedeSeleccionadaExcel = 'sanare'; // Selector de Sede por defecto

  bool _upNombre = true;
  bool _upPrecio = true;
  bool _upUnidad = true;
  bool _upCategoria = true;

  bool _estaProcesando = false;
  double _progresoCarga = 0.0;
  String _mensajeEstado = 'Sistema listo. Esperando archivo...';
  List<String> _listaErrores = [];

  // Paleta de colores
  final Color _bgScaffold = const Color(0xFF0B1121);
  final Color _bgCard = const Color(0xFF151E32);
  final Color _accentColor = const Color(0xFF10B981); // Verde Esmeralda
  final Color _bojoColor = const Color(0xFFEF6C00); // Naranja Bojó
  final Color _primaryBlue = const Color(0xFF3B82F6); // Azul Corporativo

  void _cambiarModo(String modo) {
    setState(() {
      _modoSeleccionado = modo;
      if (modo == 'PRECIOS') {
        _upNombre = false;
        _upPrecio = true;
        _upUnidad = false;
        _upCategoria = false;
      } else if (modo == 'CATALOGO') {
        _upNombre = true;
        _upPrecio = true;
        _upUnidad = true;
        _upCategoria = true;
      } else if (modo == 'STOCK' || modo == 'CODIGOS') {
        _upNombre = false;
        _upPrecio = false;
        _upUnidad = false;
        _upCategoria = false;
      }
    });
  }

  Future<void> _ejecutarSubida() async {
    setState(() {
      _estaProcesando = true;
      _progresoCarga = 0.0;
      _mensajeEstado = 'Cargando y analizando estructura del archivo...';
      _listaErrores.clear();
    });

    final resultado = await _excelService.procesarExcelModular(
      modo: _modoSeleccionado,
      upNombre: _upNombre,
      upPrecio: _upPrecio,
      upUnidad: _upUnidad,
      upCategoria: _upCategoria,
      sede: _sedeSeleccionadaExcel,
      onProgress: (progreso) => setState(() => _progresoCarga = progreso),
    );

    setState(() {
      _estaProcesando = false;
      _mensajeEstado = resultado['mensaje'];
      if (resultado['errores'] != null) {
        _listaErrores = List<String>.from(resultado['errores']);
      }
    });
  }

  void _verDetallesHistorial(Map<String, dynamic> data) {
    List modificados = data['modificados'] ?? [];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reporte de Operación',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${data['procesados']} productos afectados',
              style: GoogleFonts.dmSans(color: _accentColor, fontSize: 13),
            ),
          ],
        ),
        content: SizedBox(
          width: 500,
          height: 400,
          child: modificados.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox_rounded,
                        color: Colors.white.withValues(alpha: 0.2),
                        size: 50,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No hay detalles registrados.',
                        style: GoogleFonts.dmSans(color: Colors.white54),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: modificados.length,
                  separatorBuilder: (c, i) =>
                      const Divider(color: Colors.white10),
                  itemBuilder: (c, i) {
                    var item = modificados[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _accentColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: _accentColor,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        item['nombre'] ?? 'Sin Nombre',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'ID: ${item['id']} ${item['accion'] != null ? '• ${item['accion']}' : ''}',
                        style: GoogleFonts.dmSans(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar Panel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool esDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: _bgScaffold,
      body: Padding(
        padding: EdgeInsets.all(esDesktop ? 40 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER MODERNO
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _primaryBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.cloud_sync_rounded,
                    color: _primaryBlue,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sincronización de Base de Datos',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Motor de integración masiva para Catálogo, Precios y Stock Multisucursal.',
                      style: GoogleFonts.dmSans(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ).animate().fadeIn().slideX(),
            const SizedBox(height: 30),

            // CUERPO PRINCIPAL (Split View)
            Expanded(
              child: Flex(
                direction: esDesktop ? Axis.horizontal : Axis.vertical,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==========================================
                  // PANEL IZQUIERDO: CONFIGURADOR (WORKFLOW)
                  // ==========================================
                  Expanded(
                    flex: esDesktop ? 10 : 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _bgCard,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 30,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(35),
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStepHeader(
                              1,
                              'Definir Tarea',
                              'Selecciona el tipo de actualización a ejecutar.',
                            ),
                            const SizedBox(height: 20),
                            _buildSelectorDeModo(),

                            const SizedBox(height: 40),

                            if (_modoSeleccionado == 'STOCK') ...[
                              _buildStepHeader(
                                2,
                                'Destino Logístico',
                                '¿A qué sucursal pertenece este inventario?',
                              ),
                              const SizedBox(height: 20),
                              _buildSelectorDeSede(),
                              const SizedBox(height: 40),
                            ],

                            _buildStepHeader(
                              _modoSeleccionado == 'STOCK' ? 3 : 2,
                              'Instrucciones de Montura',
                              'Estructura obligatoria del archivo Excel.',
                            ),
                            const SizedBox(height: 20),
                            _buildSelectorDeColumnas(),

                            const SizedBox(height: 40),

                            _buildStepHeader(
                              _modoSeleccionado == 'STOCK' ? 4 : 3,
                              'Ejecución',
                              'Sube el archivo Excel para procesar.',
                            ),
                            const SizedBox(height: 20),
                            _buildBarraDeCarga(),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn().slideY(begin: 0.1),

                  SizedBox(
                    width: esDesktop ? 30 : 0,
                    height: esDesktop ? 0 : 30,
                  ),

                  // ==========================================
                  // PANEL DERECHO: CONSOLA Y MONITOR
                  // ==========================================
                  Expanded(
                    flex: esDesktop ? 11 : 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _bgCard,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.05),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 30,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: _buildPanelDerechoTabs(),
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // UI WIDGETS: PANEL IZQUIERDO (CONFIGURACIÓN)
  // =====================================================================
  Widget _buildStepHeader(int numStep, String titulo, String subtitulo) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _primaryBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            numStep.toString(),
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitulo,
              style: GoogleFonts.dmSans(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSelectorDeModo() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Wrap(
          spacing: 15,
          runSpacing: 15,
          children: [
            _modoCard(
              'Catálogo Completo',
              'Crear o sobrescribir todo',
              Icons.library_books_rounded,
              'CATALOGO',
              constraints.maxWidth,
            ),
            _modoCard(
              'Solo Precios',
              'Actualización ultra rápida',
              Icons.price_change_rounded,
              'PRECIOS',
              constraints.maxWidth,
            ),
            _modoCard(
              'Actualizar Stock',
              'Gestión multisucursal',
              Icons.inventory_rounded,
              'STOCK',
              constraints.maxWidth,
            ),
            _modoCard(
              'Ligar Códigos',
              'Añadir código de barras',
              Icons.qr_code_rounded,
              'CODIGOS',
              constraints.maxWidth,
            ),
          ],
        );
      },
    );
  }

  Widget _modoCard(
    String titulo,
    String desc,
    IconData icono,
    String valor,
    double maxWidth,
  ) {
    bool activo = _modoSeleccionado == valor;
    double cardWidth = (maxWidth - 15) / 2; // Dos columnas perfectas

    return InkWell(
      onTap: () => _cambiarModo(valor),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: cardWidth > 200 ? cardWidth : double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: activo
              ? _primaryBlue.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: activo
                ? _primaryBlue.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.05),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: activo
                    ? _primaryBlue
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icono,
                color: activo ? Colors.white : Colors.white54,
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: GoogleFonts.dmSans(
                      color: activo ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: GoogleFonts.dmSans(
                      color: activo
                          ? _primaryBlue.withValues(alpha: 0.8)
                          : Colors.white38,
                      fontSize: 11,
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

  Widget _buildSelectorDeSede() {
    return Row(
      children: [
        Expanded(
          child: _sedeCard(
            'Sede Sanare',
            'sanare',
            Icons.storefront_rounded,
            _accentColor,
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: _sedeCard(
            'Sede Bojó',
            'bojo',
            Icons.landscape_rounded,
            _bojoColor,
          ),
        ),
      ],
    );
  }

  Widget _sedeCard(
    String titulo,
    String valor,
    IconData icon,
    Color colorSede,
  ) {
    bool activo = _sedeSeleccionadaExcel == valor;
    return InkWell(
      onTap: () => setState(() => _sedeSeleccionadaExcel = valor),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: activo
              ? colorSede.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: activo
                ? colorSede.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.05),
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: activo ? colorSede : Colors.white54, size: 36),
            const SizedBox(height: 10),
            Text(
              titulo,
              style: GoogleFonts.poppins(
                color: activo ? Colors.white : Colors.white54,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INSTRUCCIONES COMPLETAS Y EXPLICITAS RESTAURADAS
  Widget _buildSelectorDeColumnas() {
    if (_modoSeleccionado == 'STOCK') {
      return _instruccionCaja(
        color: Colors.amber,
        icono: Icons.warning_amber_rounded,
        titulo: 'Reglas de Excel (Stock Multisucursal)',
        instrucciones:
            'Columna A: CÓDIGO DEL PRODUCTO.\n'
            'Columna B: STOCK REAL EN TIENDA (Ej: 15).\n'
            'Columna C: LÍMITE DE SEGURIDAD INDIVIDUAL (Opcional. Ej: 2).\n\n'
            'Importante: Si un producto registrado en la nube NO viene en este archivo Excel, el sistema lo declarará como AGOTADO (0) automáticamente en la sede seleccionada.',
      );
    } else if (_modoSeleccionado == 'CODIGOS') {
      return _instruccionCaja(
        color: _primaryBlue,
        icono: Icons.qr_code_rounded,
        titulo: 'Reglas de Excel (Ligar Códigos)',
        instrucciones:
            'Columna A: CÓDIGO PRINCIPAL ACTUAL.\n'
            'Columna B: NUEVO CÓDIGO (Código de barras escaneado).',
      );
    } else if (_modoSeleccionado == 'PRECIOS') {
      return _instruccionCaja(
        color: _accentColor,
        icono: Icons.price_change_rounded,
        titulo: 'Reglas de Excel (Actualizar Precios)',
        instrucciones:
            'Columna A: CÓDIGO DEL PRODUCTO.\n'
            'Columna B: NOMBRE (Opcional, de referencia visual para el administrador).\n'
            'Columna C: PRECIO NUEVO EN DÓLARES.',
      );
    } else {
      // MODO CATALOGO
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _instruccionCaja(
            color: Colors.purpleAccent,
            icono: Icons.library_books_rounded,
            titulo: 'Reglas de Excel (Catálogo Completo)',
            instrucciones:
                'Columna A: CÓDIGO DEL PRODUCTO (Obligatorio).\n'
                'Columna B: NOMBRE DEL PRODUCTO.\n'
                'Columna C: PRECIO (Referencia en \$).\n'
                'Columna D: UNIDAD (Ej: Kg, Und, Paquete).\n'
                'Columna E: CATEGORÍA (Pasillo al que pertenece).\n'
                'Columna F: POR PESO (SI/NO) — caraotas, queso, pollo, avena...\n'
                'Columna G: PASO (1, 0.5, 0.25, 0.1) — 0.25 si el paquete trae 4.',
          ),
          const SizedBox(height: 25),
          Text(
            '¿Qué columnas de este Excel deseas actualizar en la nube?',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 15),
          Wrap(
            spacing: 15,
            runSpacing: 15,
            children: [
              _switchCol(
                'Col B: Nombre',
                _upNombre,
                (v) => setState(() => _upNombre = v),
              ),
              _switchCol(
                'Col C: Precio',
                _upPrecio,
                (v) => setState(() => _upPrecio = v),
              ),
              _switchCol(
                'Col D: Unidad',
                _upUnidad,
                (v) => setState(() => _upUnidad = v),
              ),
              _switchCol(
                'Col E: Categoría',
                _upCategoria,
                (v) => setState(() => _upCategoria = v),
              ),
            ],
          ),
        ],
      );
    }
  }

  Widget _instruccionCaja({
    required Color color,
    required IconData icono,
    required String titulo,
    required String instrucciones,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color, size: 28),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  instrucciones,
                  style: GoogleFonts.dmSans(
                    color: color.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchCol(String label, bool val, Function(bool) tap) {
    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.dmSans(
              color: val ? Colors.white : Colors.white54,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          Switch(
            value: val,
            activeColor: _primaryBlue,
            inactiveThumbColor: Colors.white30,
            inactiveTrackColor: Colors.black26,
            onChanged: tap,
          ),
        ],
      ),
    );
  }

  Widget _buildBarraDeCarga() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1121),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Estatus: ${_estaProcesando ? "Procesando..." : "En espera"}',
                style: GoogleFonts.dmSans(
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                '${(_progresoCarga * 100).toInt()}%',
                style: GoogleFonts.poppins(
                  color: _primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _estaProcesando
                  ? _progresoCarga
                  : (_progresoCarga == 1.0 ? 1.0 : 0.0),
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.05),
              color: _primaryBlue,
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: _estaProcesando ? null : _ejecutarSubida,
              icon: _estaProcesando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.cloud_upload_rounded),
              label: Text(
                _estaProcesando
                    ? 'PROCESANDO ARCHIVO...'
                    : 'SELECCIONAR Y SUBIR EXCEL',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // UI WIDGETS: PANEL DERECHO (TABS Y SALIDAS)
  // =====================================================================
  Widget _buildPanelDerechoTabs() {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.black.withValues(alpha: 0.2),
            child: TabBar(
              labelColor: _primaryBlue,
              unselectedLabelColor: Colors.white54,
              indicatorColor: _primaryBlue,
              indicatorWeight: 3,
              labelStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              unselectedLabelStyle: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(
                  icon: Icon(Icons.terminal_rounded, size: 20),
                  text: 'Terminal CLI',
                ),
                Tab(
                  icon: Icon(Icons.history_rounded, size: 20),
                  text: 'Auditoría',
                ),
                Tab(
                  icon: Icon(Icons.table_chart_rounded, size: 20),
                  text: 'Monitor Stock',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildTabConsolaHacker(),
                _buildTabHistorial(),
                const _StockPaginadoTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // LA NUEVA TERMINAL ESTILO HACKER/CLI
  Widget _buildTabConsolaHacker() {
    bool hayError =
        _mensajeEstado.toLowerCase().contains('error') ||
        _mensajeEstado.toLowerCase().contains('vacío');

    return Container(
      color: const Color(0xFF09090B), // Negro profundo de terminal
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Row(
                children: [
                  _circuloTerminal(Colors.redAccent),
                  const SizedBox(width: 8),
                  _circuloTerminal(Colors.amber),
                  const SizedBox(width: 8),
                  _circuloTerminal(Colors.greenAccent),
                ],
              ),
              const SizedBox(width: 15),
              Text(
                'mibojo@server:~/admin/logs',
                style: GoogleFonts.firaCode(
                  color: Colors.white38,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white10, height: 30),

          RichText(
            text: TextSpan(
              style: GoogleFonts.firaCode(fontSize: 13, height: 1.6),
              children: [
                const TextSpan(
                  text: 'root@mibojo',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const TextSpan(
                  text: ':\$ ',
                  style: TextStyle(color: Colors.white),
                ),
                const TextSpan(
                  text: 'sys.status()\n',
                  style: TextStyle(color: Colors.white54),
                ),
                TextSpan(
                  text: '> $_mensajeEstado\n\n',
                  style: TextStyle(
                    color: hayError ? Colors.redAccent : Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const TextSpan(
                  text: 'root@mibojo',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const TextSpan(
                  text: ':\$ ',
                  style: TextStyle(color: Colors.white),
                ),
                TextSpan(
                  text: 'sys.get_errors() --count=${_listaErrores.length}\n',
                  style: const TextStyle(color: Colors.white54),
                ),
              ],
            ),
          ),

          // Lista de errores tipo CLI
          Expanded(
            child: _listaErrores.isEmpty
                ? Text(
                    '> [OK] Ninguna alerta detectada en el último ciclo.',
                    style: GoogleFonts.firaCode(
                      color: Colors.white30,
                      fontSize: 13,
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _listaErrores.length,
                    itemBuilder: (c, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '[WARN] ${_listaErrores[i]}',
                        style: GoogleFonts.firaCode(
                          color: Colors.amber,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _circuloTerminal(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildTabHistorial() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('historial_actualizaciones')
          .orderBy('fecha', descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return Center(child: CircularProgressIndicator(color: _primaryBlue));
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return Center(
            child: Text(
              'Sin registros de auditoría.',
              style: GoogleFonts.dmSans(color: Colors.white24),
            ),
          );

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (c, i) =>
              const Divider(color: Colors.white10, height: 1),
          itemBuilder: (c, i) {
            var data = snapshot.data!.docs[i].data() as Map<String, dynamic>;
            Timestamp? ts = data['fecha'];
            String fecha = ts != null
                ? "${ts.toDate().day.toString().padLeft(2, '0')}/${ts.toDate().month.toString().padLeft(2, '0')} • ${ts.toDate().hour.toString().padLeft(2, '0')}:${ts.toDate().minute.toString().padLeft(2, '0')}"
                : 'Fecha desc.';
            String modo = data['modo'] ?? 'N/A';
            String sedeAfec = data['sede_afectada'] ?? 'Todas';

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 10,
              ),
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.history_rounded,
                  color: _primaryBlue,
                  size: 24,
                ),
              ),
              title: Row(
                children: [
                  Text(
                    'Op: $modo',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (modo == 'STOCK') ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        sedeAfec.toUpperCase(),
                        style: GoogleFonts.dmSans(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Fecha: $fecha\nModificados: ${data['procesados']} | Alertas: ${data['errores'] ?? 0}',
                  style: GoogleFonts.dmSans(
                    color: Colors.white54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.05),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _verDetallesHistorial(data),
                child: const Text('Ver Log'),
              ),
            );
          },
        );
      },
    );
  }
}

// =====================================================================
// WIDGET ADJUNTO: STOCK ACTUAL (Monitor Dashboard Premium)
// =====================================================================
class _StockPaginadoTab extends StatefulWidget {
  const _StockPaginadoTab();
  @override
  State<_StockPaginadoTab> createState() => _StockPaginadoTabState();
}

class _StockPaginadoTabState extends State<_StockPaginadoTab> {
  int _paginaActual = 0;
  final int _porPagina = 15;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('productos')
          .where('enExistencia', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
          );
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return Center(
            child: Text(
              'Base de datos vacía o inactiva.',
              style: GoogleFonts.dmSans(color: Colors.white30),
            ),
          );

        var todosLosProductos = snapshot.data!.docs;
        int totalProductos = todosLosProductos.length;
        int totalPaginas = (totalProductos / _porPagina).ceil();

        int start = _paginaActual * _porPagina;
        int end = start + _porPagina;
        if (end > totalProductos) end = totalProductos;
        var productosPaginados = todosLosProductos.sublist(start, end);

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 25),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.02),
                border: const Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'PRODUCTO',
                      style: GoogleFonts.inter(
                        color: Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'CÓDIGO',
                      style: GoogleFonts.inter(
                        color: Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Center(
                      child: Text(
                        'SANARE',
                        style: GoogleFonts.inter(
                          color: const Color(0xFF10B981),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Center(
                      child: Text(
                        'BOJÓ',
                        style: GoogleFonts.inter(
                          color: const Color(0xFFEF6C00),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 10),
                physics: const BouncingScrollPhysics(),
                itemCount: productosPaginados.length,
                itemBuilder: (c, i) {
                  var p = productosPaginados[i].data() as Map<String, dynamic>;
                  String img = p['imageUrl'] ?? '';
                  int sanare = p['stock_sanare'] ?? 0;
                  int bojo = p['stock_bojo'] ?? 0;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 25,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white10)),
                    ),
                    child: Row(
                      children: [
                        // Col 1: Imagen y Nombre
                        Expanded(
                          flex: 3,
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  color: Colors.black26,
                                  child: img.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: img,
                                          fit: BoxFit.cover,
                                          errorWidget: (c, u, e) => const Icon(
                                            Icons.image_not_supported,
                                            color: Colors.white24,
                                            size: 16,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.inventory_2_rounded,
                                          color: Colors.white24,
                                          size: 16,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  p['nombre'] ?? 'Sin nombre',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            productosPaginados[i].id,
                            style: GoogleFonts.firaCode(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Center(
                            child: _badgeStock(sanare, const Color(0xFF10B981)),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Center(
                            child: _badgeStock(bojo, const Color(0xFFEF6C00)),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 25),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Colors.white10)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Catálogo: $totalProductos items',
                    style: GoogleFonts.dmSans(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          color: _paginaActual > 0
                              ? Colors.white
                              : Colors.white24,
                        ),
                        onPressed: _paginaActual > 0
                            ? () => setState(() => _paginaActual--)
                            : null,
                      ),
                      Text(
                        ' Pág. ${_paginaActual + 1} de $totalPaginas ',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          color: _paginaActual < totalPaginas - 1
                              ? Colors.white
                              : Colors.white24,
                        ),
                        onPressed: _paginaActual < totalPaginas - 1
                            ? () => setState(() => _paginaActual++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _badgeStock(int cantidad, Color colorSede) {
    bool critico = cantidad <= 5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: critico
            ? Colors.redAccent.withValues(alpha: 0.15)
            : colorSede.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: critico
              ? Colors.redAccent.withValues(alpha: 0.5)
              : colorSede.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        cantidad.toString(),
        style: GoogleFonts.firaCode(
          color: critico ? Colors.redAccent : colorSede,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

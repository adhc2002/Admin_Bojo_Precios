import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MantenimientoDbScreen extends StatefulWidget {
  const MantenimientoDbScreen({super.key});

  @override
  State<MantenimientoDbScreen> createState() => _MantenimientoDbScreenState();
}

class _MantenimientoDbScreenState extends State<MantenimientoDbScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _procesando = false;
  bool _escaneoCompletado = false;

  // Contadores
  int _totalProductos = 0;
  int _stockNegativo = 0;
  int _fantasmasActivos = 0;
  int _erroresDeFormato = 0;

  int _pedidosPrueba = 0;
  int _cajasPrueba = 0;
  int _notificacionesPrueba = 0;
  int _clientesPrueba = 0;

  List<String> _logProblemas = [];

  final Color _bgScaffold = const Color(0xFF0B1121);
  final Color _bgCard = const Color(0xFF151E32);
  final Color _primaryBlue = const Color(0xFF3B82F6);
  final Color _warningColor = const Color(0xFFF59E0B);
  final Color _dangerColor = const Color(0xFFEF4444);
  final Color _successColor = const Color(0xFF10B981);

  // ====================================================================
  // 1. LÓGICA DE ESCANEO PROFUNDO (Atrapa errores por documento)
  // ====================================================================
  Future<void> _escanearBaseDeDatos() async {
    setState(() {
      _procesando = true;
      _escaneoCompletado = false;
      _totalProductos = 0;
      _stockNegativo = 0;
      _fantasmasActivos = 0;
      _erroresDeFormato = 0;
      _logProblemas.clear();
    });

    try {
      var snapshot = await _db.collection('productos').get();
      _totalProductos = snapshot.docs.length;

      for (var doc in snapshot.docs) {
        String id = doc.id;
        String nombre = "ID: $id";

        try {
          var data = doc.data();
          nombre = data['nombre'] ?? 'Sin nombre';

          // 1. Detección de Formatos Corruptos (Lo que hacía crashear la app)
          bool formatoRoto = false;
          if (data['precio'] != null && data['precio'] is! num) {
            _logProblemas.add(
              '⚠️ FORMATO PRECIO | $nombre (Es un ${data['precio'].runtimeType})',
            );
            formatoRoto = true;
          }
          if (data['stock_sanare'] != null && data['stock_sanare'] is! num) {
            _logProblemas.add(
              '⚠️ FORMATO STOCK S | $nombre (Es un ${data['stock_sanare'].runtimeType})',
            );
            formatoRoto = true;
          }
          if (data['stock_bojo'] != null && data['stock_bojo'] is! num) {
            _logProblemas.add(
              '⚠️ FORMATO STOCK B | $nombre (Es un ${data['stock_bojo'].runtimeType})',
            );
            formatoRoto = true;
          }

          if (formatoRoto) {
            _erroresDeFormato++;
            continue; // Si el formato está roto, no probamos la matemática para que no crashee aquí
          }

          // Matemática Segura (Ya verificamos que son 'num')
          double stockSanare = (data['stock_sanare'] ?? 0).toDouble();
          double stockBojo = (data['stock_bojo'] ?? 0).toDouble();
          bool activo =
              data['enExistencia'] == true || data['enExistencia'] == 'true';

          if (stockSanare < 0 || stockBojo < 0) {
            _stockNegativo++;
            _logProblemas.add(
              '🔻 STOCK NEGATIVO | $nombre (S:$stockSanare, B:$stockBojo)',
            );
          }

          if (activo && stockSanare <= 0 && stockBojo <= 0) {
            _fantasmasActivos++;
            _logProblemas.add('👻 FANTASMA ACTIVO | $nombre');
          }
        } catch (e) {
          _erroresDeFormato++;
          _logProblemas.add('❌ CRASH EN DOC | $nombre: $e');
        }
      }

      setState(() {
        _procesando = false;
        _escaneoCompletado = true;
        if (_logProblemas.isEmpty)
          _logProblemas.add('✅ ¡Todo limpio! Tu base de datos es de hierro.');
      });
    } catch (e) {
      setState(() {
        _procesando = false;
        _logProblemas.add('❌ Error Global: $e');
      });
    }
  }

  // ====================================================================
  // ====================================================================
  // 2. REPARADOR DE FORMATOS
  // ====================================================================
  Future<void> _repararFormatosCorruptos() async {
    setState(() => _procesando = true);

    double parseToDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      if (val is String)
        return double.tryParse(val.replaceAll(',', '.')) ?? 0.0;
      return 0.0;
    }

    bool parseToBool(dynamic val) {
      if (val == null) return false;
      if (val is bool) return val;
      if (val is String) return val.toLowerCase() == 'true';
      if (val is num) return val > 0;
      return false;
    }

    try {
      var snapshot = await _db.collection('productos').get();
      var batch = _db.batch();
      int operaciones = 0;

      for (var doc in snapshot.docs) {
        var data = doc.data();
        Map<String, dynamic> updates = {};

        if (data['precio'] != null && data['precio'] is! num)
          updates['precio'] = parseToDouble(data['precio']);
        if (data['stock_sanare'] != null && data['stock_sanare'] is! num)
          updates['stock_sanare'] = parseToDouble(data['stock_sanare']);
        if (data['stock_bojo'] != null && data['stock_bojo'] is! num)
          updates['stock_bojo'] = parseToDouble(data['stock_bojo']);
        if (data['enExistencia'] != null && data['enExistencia'] is! bool)
          updates['enExistencia'] = parseToBool(data['enExistencia']);

        if (updates.isNotEmpty) {
          batch.update(doc.reference, updates);
          operaciones++;
          if (operaciones >= 400) {
            await batch.commit();
            batch = _db.batch();
            operaciones = 0;
          }
        }
      }
      if (operaciones > 0) await batch.commit();

      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Formatos Nativos Reparados.'),
            backgroundColor: Colors.green,
          ),
        );
      await _escanearBaseDeDatos();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
    } finally {
      setState(() => _procesando = false);
    }
  }

  // ====================================================================
  // 🧹 3. LÓGICA DE LIMPIEZA LÓGICA (Fantasmas y Negativos)
  // ====================================================================
  Future<void> _limpiarAnomalias() async {
    setState(() => _procesando = true);
    try {
      var snapshot = await _db.collection('productos').get();
      var batch = _db.batch();
      int operaciones = 0;

      for (var doc in snapshot.docs) {
        var data = doc.data();
        double stockSanare = (data['stock_sanare'] ?? 0).toDouble();
        double stockBojo = (data['stock_bojo'] ?? 0).toDouble();
        bool activo = data['enExistencia'] == true;

        Map<String, dynamic> updates = {};

        if (stockSanare < 0) updates['stock_sanare'] = 0.0;
        if (stockBojo < 0) updates['stock_bojo'] = 0.0;
        if (activo && stockSanare <= 0 && stockBojo <= 0)
          updates['enExistencia'] = false;

        if (updates.isNotEmpty) {
          batch.update(doc.reference, updates);
          operaciones++;
          if (operaciones >= 400) {
            await batch.commit();
            batch = _db.batch();
            operaciones = 0;
          }
        }
      }
      if (operaciones > 0) await batch.commit();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Anomalías matemáticas corregidas.'),
            backgroundColor: Colors.green,
          ),
        );
      await _escanearBaseDeDatos();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
    } finally {
      setState(() => _procesando = false);
    }
  }

  // ====================================================================
  // 🧹 4. LIMPIEZA DE REGISTROS DE PRUEBA
  // ====================================================================
  Future<void> _escanearRegistrosPrueba() async {
    setState(() {
      _procesando = true;
      _pedidosPrueba = 0;
      _cajasPrueba = 0;
      _notificacionesPrueba = 0;
      _clientesPrueba = 0;
      _logProblemas.clear();
    });

    try {
      final pedidosSnap = await _db.collection('pedidos').get();
      for (final doc in pedidosSnap.docs) {
        final data = doc.data();
        final codigo = data['codigo'] ?? '';
        final clienteNombre = data['cliente_nombre'] ?? '';
        if (codigo.isEmpty || 
            clienteNombre.toLowerCase().contains('test') ||
            clienteNombre.toLowerCase().contains('prueba') ||
            codigo.startsWith('TEST')) {
          _pedidosPrueba++;
        }
      }

      final cajasSnap = await _db.collection('cajas_abiertas').get();
      for (final doc in cajasSnap.docs) {
        final data = doc.data();
        final socioNombre = data['socio_nombre'] ?? '';
        if (socioNombre.toLowerCase().contains('test') ||
            socioNombre.toLowerCase().contains('prueba')) {
          _cajasPrueba++;
        }
      }

      final notifsSnap = await _db.collection('notificaciones').get();
      for (final doc in notifsSnap.docs) {
        final data = doc.data();
        final titulo = data['titulo'] ?? '';
        final mensaje = data['mensaje'] ?? '';
        if (titulo.toLowerCase().contains('test') ||
            titulo.toLowerCase().contains('prueba') ||
            mensaje.toLowerCase().contains('test') ||
            mensaje.toLowerCase().contains('prueba')) {
          _notificacionesPrueba++;
        }
      }

      final clientesSnap = await _db.collection('clientes_app').get();
      for (final doc in clientesSnap.docs) {
        final data = doc.data();
        final nombre = data['nombre'] ?? '';
        final cedula = data['cedula'] ?? '';
        if (nombre.toLowerCase().contains('test') ||
            nombre.toLowerCase().contains('prueba') ||
            cedula.startsWith('000') ||
            cedula == '12345678') {
          _clientesPrueba++;
        }
      }

      final total = _pedidosPrueba + _cajasPrueba + _notificacionesPrueba + _clientesPrueba;
      
      setState(() {
        _procesando = false;
        _escaneoCompletado = true;
        _logProblemas.add('🔍 ESCANEO DE PRUEBA COMPLETADO');
        _logProblemas.add('   Pedidos de prueba: $_pedidosPrueba');
        _logProblemas.add('   Cajas de prueba: $_cajasPrueba');
        _logProblemas.add('   Notificaciones de prueba: $_notificacionesPrueba');
        _logProblemas.add('   Clientes de prueba: $_clientesPrueba');
        _logProblemas.add('   TOTAL: $total registros a eliminar');
        if (total == 0) {
          _logProblemas.add('✅ No se encontraron registros de prueba.');
        }
      });
    } catch (e) {
      setState(() {
        _procesando = false;
        _logProblemas.add('❌ Error al escanear pruebas: $e');
      });
    }
  }

  Future<void> _eliminarRegistrosPrueba() async {
    if (_pedidosPrueba + _cajasPrueba + _notificacionesPrueba + _clientesPrueba == 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No hay registros de prueba para eliminar.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bgCard,
        title: Text('Confirmar Eliminación', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Se eliminarán:\n'
          '• $_pedidosPrueba pedidos\n'
          '• $_cajasPrueba cajas\n'
          '• $_notificacionesPrueba notificaciones\n'
          '• $_clientesPrueba clientes\n\n'
          'Esta acción NO se puede deshacer.',
          style: GoogleFonts.dmSans(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancelar', style: GoogleFonts.dmSans(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _dangerColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Eliminar', style: GoogleFonts.dmSans(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _procesando = true;
      _logProblemas.clear();
      _logProblemas.add('🗑️ INICIANDO ELIMINACIÓN...');
    });

    try {
      int eliminados = 0;

      if (_pedidosPrueba > 0) {
        final pedidosSnap = await _db.collection('pedidos').get();
        final batch = _db.batch();
        int ops = 0;
        for (final doc in pedidosSnap.docs) {
          final data = doc.data();
          final codigo = data['codigo'] ?? '';
          final clienteNombre = data['cliente_nombre'] ?? '';
          if (codigo.isEmpty || 
              clienteNombre.toLowerCase().contains('test') ||
              clienteNombre.toLowerCase().contains('prueba') ||
              codigo.startsWith('TEST')) {
            batch.delete(doc.reference);
            ops++;
            eliminados++;
            if (ops >= 400) {
              await batch.commit();
              _logProblemas.add('   ✓ Pedidos eliminados: $eliminados');
            }
          }
        }
        if (ops > 0) await batch.commit();
        _logProblemas.add('✅ Pedidos de prueba eliminados: $eliminados');
      }

      if (_cajasPrueba > 0) {
        final cajasSnap = await _db.collection('cajas_abiertas').get();
        final batch = _db.batch();
        int ops = 0;
        int elimCajas = 0;
        for (final doc in cajasSnap.docs) {
          final data = doc.data();
          final socioNombre = data['socio_nombre'] ?? '';
          if (socioNombre.toLowerCase().contains('test') ||
              socioNombre.toLowerCase().contains('prueba')) {
            batch.delete(doc.reference);
            ops++;
            elimCajas++;
            if (ops >= 400) await batch.commit();
          }
        }
        if (ops > 0) await batch.commit();
        _logProblemas.add('✅ Cajas de prueba eliminadas: $elimCajas');
      }

      if (_notificacionesPrueba > 0) {
        final notifsSnap = await _db.collection('notificaciones').get();
        final batch = _db.batch();
        int ops = 0;
        int elimNotifs = 0;
        for (final doc in notifsSnap.docs) {
          final data = doc.data();
          final titulo = data['titulo'] ?? '';
          final mensaje = data['mensaje'] ?? '';
          if (titulo.toLowerCase().contains('test') ||
              titulo.toLowerCase().contains('prueba') ||
              mensaje.toLowerCase().contains('test') ||
              mensaje.toLowerCase().contains('prueba')) {
            batch.delete(doc.reference);
            ops++;
            elimNotifs++;
            if (ops >= 400) await batch.commit();
          }
        }
        if (ops > 0) await batch.commit();
        _logProblemas.add('✅ Notificaciones de prueba eliminadas: $elimNotifs');
      }

      if (_clientesPrueba > 0) {
        final clientesSnap = await _db.collection('clientes_app').get();
        final batch = _db.batch();
        int ops = 0;
        int elimClientes = 0;
        for (final doc in clientesSnap.docs) {
          final data = doc.data();
          final nombre = data['nombre'] ?? '';
          final cedula = data['cedula'] ?? '';
          if (nombre.toLowerCase().contains('test') ||
              nombre.toLowerCase().contains('prueba') ||
              cedula.startsWith('000') ||
              cedula == '12345678') {
            batch.delete(doc.reference);
            ops++;
            elimClientes++;
            if (ops >= 400) await batch.commit();
          }
        }
        if (ops > 0) await batch.commit();
        _logProblemas.add('✅ Clientes de prueba eliminados: $elimClientes');
      }

      _logProblemas.add('');
      _logProblemas.add('🎉 LIMPIEZA COMPLETADA');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Registros de prueba eliminados.'),
            backgroundColor: Colors.green,
          ),
        );
      }

      await _escanearRegistrosPrueba();
    } catch (e) {
      setState(() {
        _logProblemas.add('❌ Error durante la eliminación: $e');
      });
    } finally {
      setState(() => _procesando = false);
    }
  }

  // ====================================================================
  // UI: PANTALLA PRINCIPAL
  // ====================================================================
  @override
  Widget build(BuildContext context) {
    bool esDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: _bgScaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Clínica de la Base de Datos',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildBotonAccion(
                    titulo: '1. Diagnosticar DB',
                    subtitulo: 'Lee cada documento buscando errores fatales.',
                    icono: Icons.radar_rounded,
                    color: _primaryBlue,
                    cargando: _procesando,
                    onTap: _procesando ? null : _escanearBaseDeDatos,
                  ),
                  const SizedBox(height: 15),

                  AnimatedOpacity(
                    opacity: _escaneoCompletado ? 1.0 : 0.3,
                    duration: const Duration(milliseconds: 300),
                    child: _buildBotonAccion(
                      titulo: '2. Reparar Formatos',
                      subtitulo:
                          'Fuerza todos los textos numéricos a Double/Int nativos.',
                      icono: Icons.build_circle_rounded,
                      color: _warningColor,
                      cargando: _procesando,
                      onTap: (!_escaneoCompletado || _procesando)
                          ? null
                          : _repararFormatosCorruptos,
                    ),
                  ),
                  const SizedBox(height: 15),

                  AnimatedOpacity(
                    opacity: _escaneoCompletado ? 1.0 : 0.3,
                    duration: const Duration(milliseconds: 300),
                    child: _buildBotonAccion(
                      titulo: '3. Limpiar Matemáticas',
                      subtitulo: 'Borra negativos y apaga fantasmas.',
                      icono: Icons.cleaning_services_rounded,
                      color: _successColor,
                      cargando: _procesando,
                      onTap: (!_escaneoCompletado || _procesando)
                          ? null
                          : _limpiarAnomalias,
                    ),
                  ),
                  const SizedBox(height: 25),
                  
                  // SECCIÓN: LIMPIEZA DE PRUEBAS
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.science_rounded, color: Colors.orange, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'LIMPIEZA DE PRUEBAS',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildBotonAccion(
                    titulo: '4. Escanear Pruebas',
                    subtitulo: 'Busca registros con nombres de test o pruebas.',
                    icono: Icons.search_rounded,
                    color: Colors.orange,
                    cargando: _procesando,
                    onTap: _procesando ? null : _escanearRegistrosPrueba,
                  ),
                  const SizedBox(height: 15),
                  _buildBotonAccion(
                    titulo: '5. Eliminar Pruebas',
                    subtitulo: 'Borra pedidos, cajas, notificaciones y clientes de prueba.',
                    icono: Icons.delete_forever_rounded,
                    color: _dangerColor,
                    cargando: _procesando,
                    onTap: _procesando ? null : _eliminarRegistrosPrueba,
                  ),
                ],
              ),
            ),

            if (esDesktop) const SizedBox(width: 30),

            // PANEL DERECHO: RESULTADOS Y LOGS
            Expanded(
              flex: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: _bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    // Métrica Resumen
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white10),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _metrica('Total', '$_totalProductos', Colors.white),
                          _metrica(
                            'Tipos Rotos',
                            '$_erroresDeFormato',
                            _erroresDeFormato > 0
                                ? _warningColor
                                : _successColor,
                          ),
                          _metrica(
                            'Negativos',
                            '$_stockNegativo',
                            _stockNegativo > 0 ? _dangerColor : _successColor,
                          ),
                          _metrica(
                            'Fantasmas',
                            '$_fantasmasActivos',
                            _fantasmasActivos > 0
                                ? _warningColor
                                : _successColor,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        color: const Color(0xFF050505),
                        child: _logProblemas.isEmpty
                            ? Center(
                                child: Text(
                                  'Presiona "Diagnosticar DB" para comenzar.',
                                  style: GoogleFonts.firaCode(
                                    color: Colors.white30,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: _logProblemas.length,
                                itemBuilder: (c, i) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    '> ${_logProblemas[i]}',
                                    style: GoogleFonts.firaCode(
                                      color: _logProblemas[i].contains('❌')
                                          ? Colors.redAccent
                                          : (_logProblemas[i].contains('⚠️')
                                                ? Colors.amber
                                                : Colors.white70),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn().slideX(begin: 0.05),
          ],
        ),
      ),
    );
  }

  Widget _buildBotonAccion({
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required Color color,
    Color? colorTexto,
    required bool cargando,
    VoidCallback? onTap,
  }) {
    Color txtColor = colorTexto ?? Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: onTap == null
              ? color.withValues(alpha: 0.05)
              : color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: onTap == null
                ? Colors.white10
                : color.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            cargando
                ? SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      color: txtColor,
                      strokeWidth: 3,
                    ),
                  )
                : Icon(
                    icono,
                    color: onTap == null ? Colors.white30 : txtColor,
                    size: 30,
                  ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: onTap == null ? Colors.white30 : txtColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: onTap == null ? Colors.white24 : Colors.white60,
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

  Widget _metrica(String label, String valor, Color color) {
    return Column(
      children: [
        Text(
          valor,
          style: GoogleFonts.firaCode(
            fontWeight: FontWeight.bold,
            fontSize: 28,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            color: Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

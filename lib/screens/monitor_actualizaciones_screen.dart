import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/bojo_admin_theme.dart';

const Color _monitorInk = Color(0xFF17322A);
const Color _monitorMuted = Color(0xFF83938D);

/// Pantalla de solo lectura con el historial de sincronizaciones de productos
/// (Excel Hub y script externo kristall_sync).
class MonitorActualizacionesScreen extends StatefulWidget {
  const MonitorActualizacionesScreen({super.key});

  @override
  State<MonitorActualizacionesScreen> createState() =>
      _MonitorActualizacionesScreenState();
}

class _MonitorActualizacionesScreenState
    extends State<MonitorActualizacionesScreen> {
  static const Color _bg = BojoAdminColors.paper;

  String _filtroOrigen = 'todos';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            _buildFilters(),
            const SizedBox(height: 8),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 8),
      child: Row(
        children: [
          Material(
            color: const Color(0xFFDFF2E8),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF17795A),
                  size: 21,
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
                  'Monitor de actualizaciones',
                  style: GoogleFonts.dmSans(
                    color: _monitorInk,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Historial vivo de syncs de productos (solo lectura).',
                  style: GoogleFonts.dmSans(color: _monitorMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    const filtros = [
      ('todos', 'Todos'),
      ('script', 'Script'),
      ('excel', 'Excel'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filtros.map((f) {
          final activo = _filtroOrigen == f.$1;
          return ChoiceChip(
            label: Text(
              f.$2,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: activo ? Colors.white : _monitorMuted,
              ),
            ),
            selected: activo,
            onSelected: (_) => setState(() => _filtroOrigen = f.$1),
            selectedColor: const Color(0xFF17795A),
            backgroundColor: Colors.white,
            side: BorderSide(
              color: _monitorInk.withValues(alpha: .06),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList() {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('historial_actualizaciones')
        .orderBy('fecha', descending: true)
        .limit(50);

    // Firestore no permite where !=; filtramos el origen en memoria.
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF17795A)),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'No se pudo cargar el historial.',
              style: GoogleFonts.dmSans(color: _monitorMuted, fontSize: 13),
            ),
          );
        }

        final docs = (snapshot.data?.docs ?? []).where((d) {
          if (_filtroOrigen == 'todos') return true;
          final data = d.data();
          final origen = _origenDe(data);
          return origen == _filtroOrigen;
        }).toList();

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.history_toggle_off_rounded,
                  color: _monitorMuted.withValues(alpha: .35),
                  size: 40,
                ),
                const SizedBox(height: 10),
                Text(
                  'Sin registros de actualizaciones.',
                  style: GoogleFonts.dmSans(
                    color: _monitorMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aparecerán aquí los syncs de Excel y del script Kristall.',
                  style: GoogleFonts.dmSans(color: _monitorMuted, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 4, 28, 28),
          physics: const BouncingScrollPhysics(),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final data = docs[i].data();
            return _HistorialCard(data: data);
          },
        );
      },
    );
  }

  String _origenDe(Map<String, dynamic> data) {
    final origen = (data['origen'] ?? '').toString().toLowerCase().trim();
    if (origen.isNotEmpty) return origen;
    final modo = (data['modo'] ?? '').toString().toUpperCase();
    if (modo == 'SCRIPT' || modo == 'KRISTALL') return 'script';
    return 'excel';
  }
}

class _HistorialCard extends StatelessWidget {
  const _HistorialCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final ts = data['fecha'] as Timestamp?;
    final fecha = ts != null ? _formatFecha(ts.toDate()) : 'Sin fecha';
    final modo = (data['modo'] ?? 'N/A').toString();
    final sede = (data['sede_afectada'] ?? 'Todas').toString();
    final origen = _origen();
    final estado = (data['estado'] ?? 'ok').toString();

    final procesados = _int(data['procesados']);
    final modificados = _int(
      data['modificados'] ?? _calcModificados(),
    );
    final errores = _int(data['errores']);

    final cambios = (data['cambios'] as List?)?.cast<Map>() ?? const [];

    final esScript = origen == 'script';
    final acento = esScript
        ? const Color(0xFF7A6AC6)
        : const Color(0xFF17795A);
    final acentoSoft = esScript
        ? const Color(0xFFECE8FF)
        : const Color(0xFFDFF2E8);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _monitorInk.withValues(alpha: .05)),
        boxShadow: [
          BoxShadow(
            color: _monitorInk.withValues(alpha: .035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: acentoSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  esScript ? 'SCRIPT' : 'EXCEL',
                  style: GoogleFonts.dmSans(
                    color: acento,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  modo,
                  style: GoogleFonts.dmSans(
                    color: _monitorInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (estado != 'ok')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE7E7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    estado.toUpperCase(),
                    style: GoogleFonts.dmSans(
                      color: const Color(0xFFD75B5B),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$fecha · ${sede.toUpperCase()}',
            style: GoogleFonts.dmSans(color: _monitorMuted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _stat('Procesados', procesados, acento),
              _stat('Modificados', modificados, acento),
              _stat('Errores', errores, const Color(0xFFD75B5B)),
              if (esScript) ...[
                _stat('Nuevos', _int(data['nuevos']), const Color(0xFF17795A)),
                _stat(
                  'Precio',
                  _int(data['precio_cambiado']),
                  const Color(0xFFB8860B),
                ),
                _stat(
                  'Stock',
                  _int(data['stock_cambiado']),
                  const Color(0xFFC46A1B),
                ),
                _stat(
                  'Códigos',
                  _int(data['codigos_cambiado']),
                  const Color(0xFF7A6AC6),
                ),
                _stat(
                  'Unidades',
                  _int(data['unidades_cambiado']),
                  const Color(0xFFB84A8A),
                ),
                _stat(
                  'Sin cambio',
                  _int(data['sin_cambio']),
                  _monitorMuted,
                ),
                if (data['lecturas'] != null || data['escrituras'] != null)
                  _stat(
                    'R/W',
                    '${_int(data['lecturas'])}/${_int(data['escrituras'])}',
                    const Color(0xFF3D7EA6),
                  ),
              ],
            ],
          ),
          if (cambios.isNotEmpty) ...[
            const SizedBox(height: 12),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 6),
                dense: true,
                iconColor: _monitorMuted,
                collapsedIconColor: _monitorMuted,
                title: Text(
                  'Ver cambios (${cambios.length})',
                  style: GoogleFonts.dmSans(
                    color: acento,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                children: cambios.take(100).map((c) {
                  final m = Map<String, dynamic>.from(c);
                  final tipo = (m['tipo'] ?? '').toString();
                  final codigo = (m['codigo'] ?? '').toString();
                  final nombre = (m['nombre'] ?? '').toString();
                  final campo = (m['campo'] ?? '').toString();
                  final antes = (m['antes'] ?? '').toString();
                  final despues = (m['despues'] ?? '').toString();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAF6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _monitorInk.withValues(alpha: .04)),
                      ),
                      child: Text(
                        tipo == 'ERROR'
                            ? 'ERROR $codigo · $campo'
                            : '[$tipo] $codigo $nombre · $campo: $antes → $despues',
                        style: GoogleFonts.dmSans(
                          color: _monitorInk,
                          fontSize: 10.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _origen() {
    final origen = (data['origen'] ?? '').toString().toLowerCase().trim();
    if (origen.isNotEmpty) return origen;
    final modo = (data['modo'] ?? '').toString().toUpperCase();
    if (modo == 'SCRIPT' || modo == 'KRISTALL') return 'script';
    return 'excel';
  }

  int? _calcModificados() {
    final nuevos = _int(data['nuevos']);
    final actualizados = _int(data['actualizados']);
    if (nuevos == 0 && actualizados == 0) return null;
    return nuevos + actualizados;
  }

  static int _int(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  static String _formatFecha(DateTime d) {
    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final dd = d.day.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final ss = d.second.toString().padLeft(2, '0');
    return '$dd ${meses[d.month - 1]} $hh:$mm:$ss';
  }

  Widget _stat(String label, dynamic value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.dmSans(
              color: _monitorMuted,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '$value',
            style: GoogleFonts.dmSans(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

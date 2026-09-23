import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/web_analytics_service.dart';

class DispositivosScreen extends StatefulWidget {
  const DispositivosScreen({super.key});

  @override
  State<DispositivosScreen> createState() => _DispositivosScreenState();
}

class _DispositivosScreenState extends State<DispositivosScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final WebAnalyticsService _analyticsService = WebAnalyticsService();

  // ===========================================================================
  // PALETA
  // ===========================================================================

  static const Color _bg = Color(0xFFF1F5F0);
  static const Color _paper = Color(0xFFFFFFFF);
  static const Color _paperSoft = Color(0xFFF7FAF6);
  static const Color _ink = Color(0xFF17322A);
  static const Color _inkSoft = Color(0xFF496158);
  static const Color _muted = Color(0xFF83938D);

  static const Color _green = Color(0xFF17795A);
  static const Color _greenSoft = Color(0xFFDFF2E8);

  static const Color _orange = Color(0xFFF29B52);
  static const Color _orangeSoft = Color(0xFFFFE9D4);

  static const Color _purple = Color(0xFF7A6AC6);
  static const Color _purpleSoft = Color(0xFFECE8FF);

  static const Color _red = Color(0xFFD75B5B);
  static const Color _redSoft = Color(0xFFFDE7E7);

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueSoft = Color(0xFFEFF6FF);

  // ===========================================================================
  // HELPERS
  // ===========================================================================

  String _formatearFecha(Timestamp? ts) {
    if (ts == null) return 'Sin registro';
    final d = ts.toDate();
    final hora = d.hour > 12
        ? '${d.hour - 12}'
        : (d.hour == 0 ? '12' : '${d.hour}');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    final min = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} - $hora:$min $ampm';
  }

  String _tiempoTranscurrido(Timestamp? ts) {
    if (ts == null) return '';
    final diff = DateTime.now().difference(ts.toDate());
    if (diff.inMinutes < 1) return 'Ahora mismo';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    return 'Hace ${diff.inDays}d';
  }

  // ===========================================================================
  // CLEANUP
  // ===========================================================================

  Future<void> _limpiarDispositivosWeb() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _redSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.cleaning_services_rounded,
                  color: _red, size: 17),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Limpiar Pruebas Web',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        content: const Text(
          '¿Eliminar registros de pruebas web en la colección dispositivos?',
          style: TextStyle(color: _muted, fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: _muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final snapshot = await _db.collection('dispositivos').get();
      int deleted = 0;
      WriteBatch batch = _db.batch();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final os = (data['os'] ?? '').toString().toLowerCase();
        final modelo = (data['modelo'] ?? '').toString().toLowerCase();

        if (os.contains('web') ||
            os.contains('chrome') ||
            os.contains('safari') ||
            modelo.contains('web') ||
            modelo.contains('chrome')) {
          batch.delete(doc.reference);
          deleted++;
          if (deleted % 450 == 0) {
            await batch.commit();
            batch = _db.batch();
          }
        }
      }

      if (deleted % 450 != 0) await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$deleted registros web eliminados.'),
            backgroundColor: _green,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: _red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      }
    }
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWebAnalyticsSection(),
                    const SizedBox(height: 28),
                    _buildDevicesSection(),
                  ],
                ),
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
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.radar_rounded, color: Colors.white, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Radar de Dispositivos',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Monitoreo de actividad en tiempo real',
                  style: GoogleFonts.dmSans(color: _muted, fontSize: 10.5),
                ),
              ],
            ),
          ),
          Material(
            color: _redSoft,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: _limpiarDispositivosWeb,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: _redSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cleaning_services_rounded,
                        color: _red, size: 17),
                    const SizedBox(width: 8),
                    Text(
                      'Limpiar web',
                      style: GoogleFonts.dmSans(
                        color: _red,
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
  // WEB ANALYTICS
  // ===========================================================================

  Widget _buildWebAnalyticsSection() {
    return FutureBuilder<WebAnalyticsSnapshot>(
      future: _analyticsService.getAnalytics(),
      builder: (context, analyticsSnapshot) {
        final data = analyticsSnapshot.data ?? WebAnalyticsSnapshot.empty();
        final isLoading =
            analyticsSnapshot.connectionState == ConnectionState.waiting;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.language_rounded, color: _purple, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Analytics Web',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (isLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // KPI Cards
            Row(
              children: [
                _MetricCard(
                  label: 'ACTIVOS AHORA',
                  value: '${data.activosAhora}',
                  icon: Icons.circle,
                  color: _green,
                  colorSoft: _greenSoft,
                ),
                const SizedBox(width: 10),
                _MetricCard(
                  label: 'VISITAS HOY',
                  value: '${data.visitasHoy}',
                  icon: Icons.calendar_today_rounded,
                  color: _blue,
                  colorSoft: _blueSoft,
                ),
                const SizedBox(width: 10),
                _MetricCard(
                  label: 'TOTAL ÚNICOS',
                  value: '${data.totalUnicos}',
                  icon: Icons.people_rounded,
                  color: _purple,
                  colorSoft: _purpleSoft,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Active users
            if (data.visitantesActivos.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _greenSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _green.withValues(alpha: .15)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: _green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'En línea ahora (${data.visitantesActivos.length})',
                          style: GoogleFonts.dmSans(
                            color: _green,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final v in data.visitantesActivos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.person_rounded,
                                color: _green, size: 15),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${v['usuario'] ?? 'Anónimo'}',
                                style: GoogleFonts.dmSans(
                                  color: _ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${v['minutos'] == 0 ? 'Ahora' : 'Hace ${v['minutos']} min'}',
                              style: GoogleFonts.dmSans(
                                color: _muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (data.ultimasVisitas.isNotEmpty) ...[
              Text(
                'Últimas visitas web',
                style: GoogleFonts.dmSans(
                  color: _inkSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              _buildWebVisitsList(data.ultimasVisitas),
            ],

            // Empty state
            if (data.totalUnicos == 0 && !isLoading)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: _paper,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _ink.withValues(alpha: .045)),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.language_rounded,
                          color: _muted.withValues(alpha: .3), size: 32),
                      const SizedBox(height: 8),
                      Text(
                        'Sin visitas web registradas',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Los visitantes aparecerán cuando usen la web',
                        style: GoogleFonts.dmSans(
                          color: _muted.withValues(alpha: .6),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWebVisitsList(List<Map<String, dynamic>> visitas) {
    final limited = visitas.length > 10 ? visitas.sublist(0, 10) : visitas;

    return Container(
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: .045)),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: limited.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final v = limited[index];
          final activo = v['activo'] == true;
          final visitasTotales = v['visitas_totales'] ?? 1;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _paperSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: activo ? _greenSoft : _orangeSoft,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.language_rounded,
                    color: activo ? _green : _orange,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${v['usuario'] ?? 'Anónimo'}',
                        style: GoogleFonts.dmSans(
                          color: _ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_tiempoTranscurrido(v['ultima_conexion'])} · $visitasTotales visita${visitasTotales > 1 ? 's' : ''}',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: activo ? _greenSoft : _paperSoft,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: activo
                          ? _green.withValues(alpha: .2)
                          : _ink.withValues(alpha: .06),
                    ),
                  ),
                  child: Text(
                    activo ? 'Activo' : 'Inactivo',
                    style: GoogleFonts.dmSans(
                      color: activo ? _green : _muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // DEVICES SECTION
  // ===========================================================================

  Widget _buildDevicesSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('dispositivos')
          .orderBy('ultima_conexion', descending: true)
          .snapshots(),
      builder: (context, devicesSnapshot) {
        if (devicesSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(color: _green),
            ),
          );
        }

        final List<QueryDocumentSnapshot> deviceList =
            devicesSnapshot.data?.docs ?? [];

        int androidCount = 0;
        int iosCount = 0;

        for (final doc in deviceList) {
          final data = doc.data() as Map<String, dynamic>;
          final os = (data['os'] ?? '').toString().toLowerCase();
          final modelo = (data['modelo'] ?? '').toString().toLowerCase();
          if (os.contains('android') || modelo.contains('android')) {
            androidCount++;
          }
          if (os.contains('ios') ||
              os.contains('iphone') ||
              modelo.contains('iphone')) {
            iosCount++;
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.devices_rounded, color: _blue, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Dispositivos Instalados',
                  style: GoogleFonts.dmSans(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _blueSoft,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${deviceList.length} total',
                    style: GoogleFonts.dmSans(
                      color: _blue,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                _MetricCard(
                  label: 'ANDROID',
                  value: '$androidCount',
                  icon: Icons.android_rounded,
                  color: _green,
                  colorSoft: _greenSoft,
                ),
                const SizedBox(width: 10),
                _MetricCard(
                  label: 'iOS',
                  value: '$iosCount',
                  icon: Icons.apple_rounded,
                  color: _ink,
                  colorSoft: _paperSoft,
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (deviceList.isEmpty)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: _paper,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _ink.withValues(alpha: .045)),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.phone_android_rounded,
                          color: _muted.withValues(alpha: .3), size: 32),
                      const SizedBox(height: 8),
                      Text(
                        'Sin dispositivos instalados',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              _buildDeviceList(deviceList),
          ],
        );
      },
    );
  }

  Widget _buildDeviceList(List<QueryDocumentSnapshot> deviceList) {
    return Container(
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _ink.withValues(alpha: .045)),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: deviceList.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final doc = deviceList[index];
          final data = doc.data() as Map<String, dynamic>;
          final modelo = (data['modelo'] ?? 'Desconocido').toString();
          final os = (data['os'] ?? '').toString();
          final version = (data['version_app'] ?? '?').toString();
          final usuario = (data['usuario_actual'] ?? 'Anónimo').toString();
          final ultimaConexion = data['ultima_conexion'] as Timestamp?;

          final osLower = os.toLowerCase();
          final modeloLower = modelo.toLowerCase();
          final isAndroid =
              osLower.contains('android') || modeloLower.contains('android');
          final isIOS =
              osLower.contains('ios') || modeloLower.contains('iphone');

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _paperSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isAndroid
                        ? _greenSoft
                        : (isIOS ? _purpleSoft : _orangeSoft),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isAndroid
                        ? Icons.android_rounded
                        : (isIOS
                            ? Icons.apple_rounded
                            : Icons.device_unknown_rounded),
                    color: isAndroid
                        ? _green
                        : (isIOS ? _purple : _orange),
                    size: 17,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        modelo,
                        style: GoogleFonts.dmSans(
                          color: _ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$usuario · v$version',
                        style: GoogleFonts.dmSans(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatearFecha(ultimaConexion),
                      style: GoogleFonts.dmSans(
                        color: _green,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isAndroid
                            ? _greenSoft
                            : (isIOS ? _purpleSoft : _orangeSoft),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        isAndroid
                            ? 'Android'
                            : (isIOS ? 'iOS' : (os.isEmpty ? 'N/A' : os)),
                        style: GoogleFonts.dmSans(
                          color: isAndroid
                              ? _green
                              : (isIOS ? _purple : _orange),
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// METRIC CARD
// =============================================================================

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.colorSoft,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color colorSoft;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _DispositivosScreenState._paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: .12)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colorSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.dmSans(
                    color: _DispositivosScreenState._muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .4,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.dmSans(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

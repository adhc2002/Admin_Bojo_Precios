import 'package:cloud_firestore/cloud_firestore.dart';

class WebAnalyticsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ===========================================================================
  // DATA MODEL
  // ===========================================================================

  /// Snapshot con todas las métricas web.
  Future<WebAnalyticsSnapshot> getAnalytics() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    final snapshot = await _db.collection('web_visitas').get();
    final docs = snapshot.docs;

    int activosAhora = 0;
    int visitasHoy = 0;
    int totalUnicos = docs.length;
    List<Map<String, dynamic>> visitantesActivos = [];
    List<Map<String, dynamic>> ultimasVisitas = [];

    for (final doc in docs) {
      final data = doc.data();
      final activo = data['activo'] == true;
      final ultimaConexion = data['ultima_conexion'] as Timestamp?;

      if (activo && ultimaConexion != null) {
        final diff = now.difference(ultimaConexion.toDate()).inMinutes;
        if (diff <= 5) {
          activosAhora++;
          visitantesActivos.add({
            'visitor_id': data['visitor_id'] ?? doc.id,
            'usuario': data['usuario'] ?? 'Anónimo',
            'ultima conexion': ultimaConexion,
            'minutos': diff,
          });
        }
      }

      if (ultimaConexion != null && ultimaConexion.toDate().isAfter(startOfDay)) {
        visitasHoy++;
      }

      ultimasVisitas.add({
        'visitor_id': data['visitor_id'] ?? doc.id,
        'usuario': data['usuario'] ?? 'Anónimo',
        'version_app': data['version_app'] ?? '?',
        'activo': activo,
        'ultima_conexion': ultimaConexion,
        'primera_visita': data['primera_visita'] as Timestamp?,
        'visitas_totales': data['visitas_totales'] ?? 1,
      });
    }

    ultimasVisitas.sort((a, b) {
      final aTime = a['ultima_conexion'] as Timestamp?;
      final bTime = b['ultima_conexion'] as Timestamp?;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });

    return WebAnalyticsSnapshot(
      activosAhora: activosAhora,
      visitasHoy: visitasHoy,
      totalUnicos: totalUnicos,
      visitantesActivos: visitantesActivos,
      ultimasVisitas: ultimasVisitas.take(50).toList(),
    );
  }

  // ===========================================================================
  // STREAM (real-time)
  // ===========================================================================

  Stream<WebAnalyticsSnapshot> watchAnalytics() {
    return _db.collection('web_visitas').snapshots().map((_) {
      return getAnalytics();
    }).asyncMap((future) => future);
  }

  // ===========================================================================
  // CLEANUP
  // ===========================================================================

  /// Limpia visitas antiguas (mayores a X días).
  Future<int> limpiarVisitasAntiguas({int diasRetention = 30}) async {
    final cutoff = DateTime.now().subtract(Duration(days: diasRetention));

    final snapshot = await _db
        .collection('web_visitas')
        .where('ultima_conexion', isLessThan: Timestamp.fromDate(cutoff))
        .get();

    int deleted = 0;
    WriteBatch batch = _db.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
      deleted++;

      if (deleted % 450 == 0) {
        await batch.commit();
        batch = _db.batch();
      }
    }

    if (deleted % 450 != 0) {
      await batch.commit();
    }

    return deleted;
  }
}

// =============================================================================
// DATA CLASS
// =============================================================================

class WebAnalyticsSnapshot {
  final int activosAhora;
  final int visitasHoy;
  final int totalUnicos;
  final List<Map<String, dynamic>> visitantesActivos;
  final List<Map<String, dynamic>> ultimasVisitas;

  const WebAnalyticsSnapshot({
    required this.activosAhora,
    required this.visitasHoy,
    required this.totalUnicos,
    required this.visitantesActivos,
    required this.ultimasVisitas,
  });

  factory WebAnalyticsSnapshot.empty() => const WebAnalyticsSnapshot(
        activosAhora: 0,
        visitasHoy: 0,
        totalUnicos: 0,
        visitantesActivos: [],
        ultimasVisitas: [],
      );
}

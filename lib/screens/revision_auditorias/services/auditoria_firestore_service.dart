import 'package:cloud_firestore/cloud_firestore.dart';

class AuditoriaFirestoreService {
  final FirebaseFirestore _db;
  AuditoriaFirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> streamReportes() =>
      _db.collection('auditoria_reportes').orderBy('hora_fin', descending: true).snapshots();

  DocumentReference<Map<String, dynamic>> _masterRef(String sede) =>
      _db.collection('configuracion_inventario').doc(sede).collection('maestro').doc('activo');

  Future<void> guardarMaestro({
    required String sede,
    required Map<String, double> stock,
    required Map<String, String> names,
    required String fileName,
  }) async {
    await _masterRef(sede).set({
      'sede': sede,
      'file_name': fileName,
      'stock': stock,
      'names': names,
      'productos': stock.length,
      'actualizado_en': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> cargarMaestro(String sede) async {
    final snap = await _masterRef(sede).get();
    if (!snap.exists || snap.data() == null) return null;
    return snap.data();
  }

  Future<void> limpiarMaestro(String sede) => _masterRef(sede).delete();

  Future<void> aprobarReporte({
    required String idReporte,
    required String sede,
  }) async {
    await _db.collection('auditoria_reportes').doc(idReporte).update({
      'estado': 'aprobado',
      'fecha_aprobacion': FieldValue.serverTimestamp(),
      'sede_aplicada': sede,
      'stock_actualizado_en_cierre': false,
    });
  }

  Future<void> aprobarYActualizarStock({
    required String idReporte,
    required List<dynamic> itemsOriginales,
    required List<dynamic> itemsRechequeados,
    required bool esRechequeado,
    required String sede,
  }) => aprobarReporte(idReporte: idReporte, sede: sede);

  Future<void> cerrarInventarioConsolidado({
    required String sede,
    required String fechaCiclo,
    required Map<String, double> physical,
    required List<String> reportes,
    required List<String> ubicaciones,
  }) async {
    if (physical.isEmpty) throw StateError('No hay conteo físico consolidado para cerrar.');

    final batch = _db.batch();
    for (final entry in physical.entries) {
      batch.update(_db.collection('productos').doc(entry.key), {
        'stock_$sede': entry.value,
        'inventario_cierre_fecha': fechaCiclo,
        'inventario_cierre_sede': sede,
      });
    }

    final cierreRef = _db.collection('cierres_inventario').doc();
    batch.set(cierreRef, {
      'sede': sede,
      'fecha_ciclo': fechaCiclo,
      'fecha_cierre': FieldValue.serverTimestamp(),
      'productos_contabilizados': physical.length,
      'reportes': reportes,
      'ubicaciones': ubicaciones,
      'estado': 'cerrado',
    });

    for (final reportId in reportes) {
      batch.update(_db.collection('auditoria_reportes').doc(reportId), {
        'stock_actualizado_en_cierre': true,
        'cierre_inventario_id': cierreRef.id,
      });
    }

    await batch.commit();
  }

  Future<void> solicitarRechequeo(String idReporte, String mensaje) =>
      _db.collection('auditoria_reportes').doc(idReporte).update({
        'estado': 'rechequeo',
        'mensaje_admin': mensaje,
      });

  Future<void> solicitarRechequeoMultiples({
    required List<String> reportIds,
    required String mensaje,
    required String sede,
    required String fechaCiclo,
  }) async {
    if (reportIds.isEmpty) return;
    final batch = _db.batch();
    final now = FieldValue.serverTimestamp();
    for (final id in reportIds.toSet()) {
      batch.update(_db.collection('auditoria_reportes').doc(id), {
        'estado': 'rechequeo',
        'mensaje_admin': mensaje,
        'rechequeo_grupal': true,
        'rechequeo_sede': sede,
        'rechequeo_fecha_ciclo': fechaCiclo,
        'rechequeo_solicitado_en': now,
      });
    }
    await batch.commit();
  }

  Future<void> eliminarReporte(String idReporte) =>
      _db.collection('auditoria_reportes').doc(idReporte).delete();

  Stream<QuerySnapshot<Map<String, dynamic>>> streamHistorial() =>
      _db.collection('historial_financiero').orderBy('fecha_cierre', descending: true).snapshots();

  Future<void> eliminarControl(String id) => _db.collection('historial_financiero').doc(id).delete();

  Future<void> archivarControl({
    required DateTime? fecha,
    required String sede,
    required double ventaSistema,
    required double faltante,
    required double ventaTeorica,
    required double totalZ,
    required double diferencia,
    required double porcentajeMerma,
    required List<Map<String, double>> reportesZ,
  }) => _db.collection('historial_financiero').add({
    'fecha_cierre': fecha != null ? Timestamp.fromDate(fecha) : FieldValue.serverTimestamp(),
    'sede': sede,
    'venta_sistema': ventaSistema,
    'faltante_auditoria': faltante,
    'venta_teorica_total': ventaTeorica,
    'total_z_maquinas': totalZ,
    'diferencia_final': diferencia,
    'porcentaje_merma': porcentajeMerma,
    'cumple_meta': porcentajeMerma <= 0.40,
    'reportes_diarios': reportesZ,
    'es_control_manual': fecha != null,
  });
}

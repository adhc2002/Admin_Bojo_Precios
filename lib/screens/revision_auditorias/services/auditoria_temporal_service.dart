import 'package:cloud_firestore/cloud_firestore.dart';

class AuditoriaTemporalService {
  final FirebaseFirestore _db;

  AuditoriaTemporalService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('auditoria_temporal');

  String _docId(String inventarioId, String productoId) =>
      '${inventarioId.replaceAll('/', '_')}__${productoId.replaceAll('/', '_')}';

  Future<bool> reservar({
    required String inventarioId,
    required String productoId,
    required String usuarioId,
    required String usuarioNombre,
    Duration duracion = const Duration(minutes: 25),
  }) async {
    final ref = _collection.doc(_docId(inventarioId, productoId));
    final now = DateTime.now();
    final expiry = now.add(duracion);

    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();

      if (data != null && data['estado'] == 'reservado') {
        final expiryRaw = data['expira_en'];
        final expiryDate = expiryRaw is Timestamp ? expiryRaw.toDate() : null;
        if (expiryDate != null && expiryDate.isAfter(now)) {
          final sameUser = data['usuario_id']?.toString() == usuarioId;
          if (!sameUser) return false;
        }
      }

      tx.set(ref, {
        'inventario_id': inventarioId,
        'producto_id': productoId,
        'usuario_id': usuarioId,
        'usuario_nombre': usuarioNombre,
        'reservado_en': Timestamp.fromDate(now),
        'expira_en': Timestamp.fromDate(expiry),
        'estado': 'reservado',
        'actualizado_en': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    });
  }

  Future<void> finalizar({
    required String inventarioId,
    required String productoId,
    required String usuarioId,
  }) async {
    final ref = _collection.doc(_docId(inventarioId, productoId));
    final snap = await ref.get();
    final data = snap.data();
    if (data == null) return;
    if (data['usuario_id']?.toString() != usuarioId) return;

    await ref.update({
      'estado': 'liberado',
      'finalizado_en': FieldValue.serverTimestamp(),
      'actualizado_en': FieldValue.serverTimestamp(),
    });
  }

  Future<void> liberar({
    required String inventarioId,
    required String productoId,
    String? usuarioId,
  }) async {
    final ref = _collection.doc(_docId(inventarioId, productoId));
    final snap = await ref.get();
    final data = snap.data();
    if (data == null) return;
    if (usuarioId != null && data['usuario_id']?.toString() != usuarioId) return;

    await ref.update({
      'estado': 'liberado',
      'liberado_en': FieldValue.serverTimestamp(),
      'actualizado_en': FieldValue.serverTimestamp(),
    });
  }

  Future<void> limpiarVencidas({required String inventarioId}) async {
    final snapshot = await _collection
        .where('inventario_id', isEqualTo: inventarioId)
        .where('estado', isEqualTo: 'reservado')
        .get();

    final now = DateTime.now();
    final batch = _db.batch();
    var changes = 0;

    for (final doc in snapshot.docs) {
      final expiry = doc.data()['expira_en'];
      final date = expiry is Timestamp ? expiry.toDate() : null;
      if (date != null && date.isBefore(now)) {
        batch.update(doc.reference, {
          'estado': 'liberado',
          'liberado_por': 'sistema',
          'liberado_en': FieldValue.serverTimestamp(),
          'actualizado_en': FieldValue.serverTimestamp(),
        });
        changes++;
      }
    }

    if (changes > 0) await batch.commit();
  }
}

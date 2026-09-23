import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ubicacion_inventario_model.dart';

class UbicacionesInventarioService {
  final FirebaseFirestore _db;

  UbicacionesInventarioService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String sede) =>
      _db.collection('configuracion_inventario').doc(sede).collection('ubicaciones');

  Stream<QuerySnapshot<Map<String, dynamic>>> stream(String sede) =>
      _collection(sede).orderBy('nombre').snapshots();

  Future<List<UbicacionInventario>> cargar(String sede) async {
    final snapshot = await _collection(sede).orderBy('nombre').get();
    return snapshot.docs.map(UbicacionInventario.fromDocument).toList();
  }

  Future<void> guardar({
    required String sede,
    String? id,
    required String nombre,
    required List<String> alias,
    bool activa = true,
  }) async {
    final cleanName = nombre.trim();
    if (cleanName.isEmpty) throw ArgumentError('La ubicación necesita un nombre.');

    final ref = id == null || id.trim().isEmpty
        ? _collection(sede).doc()
        : _collection(sede).doc(id);

    final cleanAliases = <String>{
      cleanName,
      ...alias.map((e) => e.trim()).where((e) => e.isNotEmpty),
    }.toList();

    await ref.set({
      'sede': sede,
      'nombre': cleanName,
      'alias': cleanAliases,
      'activa': activa,
      'creado_en': FieldValue.serverTimestamp(),
      'actualizado_en': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> eliminarLogicamente({
    required String sede,
    required String id,
  }) => _collection(sede).doc(id).update({
        'activa': false,
        'actualizado_en': FieldValue.serverTimestamp(),
      });

  Future<void> restaurar({required String sede, required String id}) =>
      _collection(sede).doc(id).update({
        'activa': true,
        'actualizado_en': FieldValue.serverTimestamp(),
      });
}

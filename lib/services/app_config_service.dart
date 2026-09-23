import 'package:cloud_firestore/cloud_firestore.dart';

class AppConfigService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'configuracion_app';
  final String _docId = 'principal';

  // ── LECTURA ──

  Stream<DocumentSnapshot> getConfigStream() {
    return _db.collection(_collection).doc(_docId).snapshots();
  }

  Future<DocumentSnapshot> getConfigData() async {
    return _db.collection(_collection).doc(_docId).get();
  }

  // ── ESCRITURA ──

  Future<void> saveInfoCooperativa({
    required String nombre,
    required String mision,
    required String vision,
    required String direccion,
    required String telefono,
  }) async {
    await _db.collection(_collection).doc(_docId).set({
      'info_cooperativa': {
        'nombre': nombre,
        'mision': mision,
        'vision': vision,
        'direccion': direccion,
        'telefono': telefono,
      },
    }, SetOptions(merge: true));
  }

  Future<void> saveMensajeDelDia(String mensaje, bool mostrar) async {
    await _db.collection(_collection).doc(_docId).set({
      'mensaje_del_dia': mensaje,
      'mostrar_mensaje': mostrar,
    }, SetOptions(merge: true));
  }

  Future<void> saveTema({
    required int colorPrimario,
    required int colorSecundario,
    required bool modoOscuro,
    required String fuente,
    required double radioBordes,
  }) async {
    await _db.collection(_collection).doc(_docId).set({
      'tema': {
        'color_primario': colorPrimario,
        'color_secundario': colorSecundario,
        'modo_oscuro': modoOscuro,
        'fuente': fuente,
        'radio_bordes': radioBordes,
        'fecha_actualizacion': FieldValue.serverTimestamp(),
      },
    }, SetOptions(merge: true));
  }

  Future<void> saveNumerosWhatsapp(List<Map<String, dynamic>> numeros) async {
    await _db.collection(_collection).doc(_docId).set({
      'numeros_whatsapp': numeros,
    }, SetOptions(merge: true));
  }

  // ── CARTELERA ──

  Future<void> addFotoInformativa(String imageUrl, String titulo, {String? descripcion, String? urlDestino}) async {
    final nuevaFoto = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'imageUrl': imageUrl,
      'titulo': titulo,
      'descripcion': descripcion ?? '',
      'urlDestino': urlDestino ?? '',
      'fecha_subida': Timestamp.now(),
    };
    await _db.collection(_collection).doc(_docId).set({
      'fotos_informativas': FieldValue.arrayUnion([nuevaFoto]),
    }, SetOptions(merge: true));
  }

  Future<void> deleteFotoInformativa(Map<String, dynamic> fotoAEliminar) async {
    await _db.collection(_collection).doc(_docId).update({
      'fotos_informativas': FieldValue.arrayRemove([fotoAEliminar]),
    });
  }

  // ── CATEGORÍAS (usado por inventario) ──

  Future<void> saveCategoriasGuardadas(List<String> categorias) async {
    await _db.collection(_collection).doc(_docId).set({
      'categorias_guardadas': categorias,
    }, SetOptions(merge: true));
  }
}

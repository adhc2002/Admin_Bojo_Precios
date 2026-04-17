// lib/services/app_config_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class AppConfigService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'configuracion_app';
  final String _docId = 'principal';

  Stream<DocumentSnapshot> getConfigStream() {
    return _db.collection(_collection).doc(_docId).snapshots();
  }

  Future<DocumentSnapshot> getConfigData() async {
    return _db.collection(_collection).doc(_docId).get();
  }

  Future<void> saveMensajeDelDia(String mensaje, bool mostrar) async {
    await _db.collection(_collection).doc(_docId).set({
      'mensaje_del_dia': mensaje,
      'mostrar_mensaje': mostrar,
    }, SetOptions(merge: true)); // ¡Merge es vital!
  }

  Future<void> addFotoInformativa(String imageUrl, String titulo) async {
    final nuevaFoto = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(), // ID único basado en tiempo
      'imageUrl': imageUrl,
      'titulo': titulo,
      'fecha_subida': Timestamp.now(),
    };

    await _db.collection(_collection).doc(_docId).set({
      'fotos_informativas': FieldValue.arrayUnion([nuevaFoto])
    }, SetOptions(merge: true));
  }

  Future<void> deleteFotoInformativa(Map<String, dynamic> fotoAEliminar) async {
    // arrayRemove busca el objeto EXACTO y lo borra de la lista
    await _db.collection(_collection).doc(_docId).update({
      'fotos_informativas': FieldValue.arrayRemove([fotoAEliminar])
    });
  }

  Future<void> saveAcercaDeNosotros(String texto) async {
    await _db.collection(_collection).doc(_docId).set({
      'acerca_de_nosotros': texto,
    }, SetOptions(merge: true));
  }
 
  Future<void> saveTemaApp(String nombreTema, int colorPrimario, int colorSecundario, String fondoUrl) async {
    await _db.collection(_collection).doc(_docId).set({
      'tema': {
        'nombre_temporada': nombreTema,
        'color_primario': colorPrimario,
        'color_secundario': colorSecundario,
        'fondo_url': fondoUrl,
        'fecha_actualizacion': FieldValue.serverTimestamp(),
      }
    }, SetOptions(merge: true));
  }

  Future<void> saveBotonesRapidos(List<Map<String, dynamic>> botonesPeso, List<Map<String, dynamic>> botonesUnidad) async {
    await _db.collection(_collection).doc(_docId).set({
      'botones_rapidos': {
        'peso': botonesPeso,
        'unidad': botonesUnidad,
      }
    }, SetOptions(merge: true));
  }

  Future<void> saveFondosPorHora(String manana, String tarde, String noche) async {
    await _db.collection(_collection).doc(_docId).set({
      'fondos_dinamicos': {
        'manana': manana,
        'tarde': tarde,
        'noche': noche,
      }
    }, SetOptions(merge: true));
  }

  Future<void> saveNumerosWhatsapp(List<Map<String, dynamic>> numeros) async {
    await _db.collection(_collection).doc(_docId).set({
      'numeros_whatsapp': numeros,
    }, SetOptions(merge: true));
  }
  
  Future<String?> getMensajeBienvenida() async {
    try {
      var doc = await _db.collection(_collection).doc(_docId).get();
      if (doc.exists && (doc.data() as Map<String, dynamic>).containsKey('mensaje_bienvenida')) {
        return (doc.data() as Map<String, dynamic>)['mensaje_bienvenida'];
      }
    } catch (e) {
      debugPrint("Error al obtener el mensaje de bienvenida: $e");
    }
    return null;
  }

  Future<void> updateMensajeBienvenida(String mensaje) async {
    try {
      await _db.collection(_collection).doc(_docId).set({
        'mensaje_bienvenida': mensaje,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error al actualizar el mensaje de bienvenida: $e");
    }
  }


  Future<String?> getWhatsappContacto() async {
    try {
      var doc = await _db.collection(_collection).doc(_docId).get();
      if (doc.exists && (doc.data() as Map<String, dynamic>).containsKey('whatsapp')) {
        return (doc.data() as Map<String, dynamic>)['whatsapp'];
      }
    } catch (e) {
      debugPrint("Error al obtener el número de WhatsApp: $e");
    }
    return null;
  }

  Future<void> updateWhatsappContacto(String numero) async {
    try {
      await _db.collection(_collection).doc(_docId).set({
        'whatsapp': numero,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Error al actualizar el número de WhatsApp: $e");
    }
  }
}

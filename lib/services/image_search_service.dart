import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../constants/api_keys.dart';

typedef ProgressCallback =
    void Function(int current, int total, String productName, bool success);

class ImageSearchService {
  // ===========================================================================
  // PIXABAY CONFIG
  // ===========================================================================

  // API Key de Pixabay (tier gratuito: 5,000 peticiones/día)
  // Obtén la tuya gratis en: https://pixabay.com/api/docs/
  static const String _apiKey = ApiKeys.pixabayKey;
  static const String _baseUrl = 'https://pixabay.com/api/';

  // ===========================================================================
  // CLOUDINARY CONFIG
  // ===========================================================================

  static const String _cloudName = 'dts6ffc64';
  static const String _uploadPreset = 'bojo_productos';

  // ===========================================================================
  // SEARCH
  // ===========================================================================

  /// Busca una imagen en Pixabay por término de búsqueda.
  /// Retorna la URL de la primera imagen encontrada o null.
  Future<String?> searchImage(String query) async {
    if (query.trim().isEmpty) return null;

    final cleanQuery = query.replaceAll(RegExp(r'[^\w\sáéíóúñ]'), '').trim();

    if (cleanQuery.isEmpty) return null;

    try {
      final uri = Uri.parse('$_baseUrl').replace(
        queryParameters: {
          'key': _apiKey,
          'q': cleanQuery,
          'image_type': 'photo',
          'per_page': '5',
          'safesearch': 'true',
          'min_width': '200',
          'min_height': '200',
        },
      );

      final response = await http.get(uri);

      if (response.statusCode != 200) {
        debugPrint('Pixabay error ${response.statusCode}: ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final hits = data['hits'] as List<dynamic>?;

      if (hits == null || hits.isEmpty) return null;

      final firstHit = hits.first as Map<String, dynamic>;
      return firstHit['webformatURL'] as String?;
    } catch (e) {
      debugPrint('Error searching Pixabay: $e');
      return null;
    }
  }

  // ===========================================================================
  // DOWNLOAD + UPLOAD TO CLOUDINARY
  // ===========================================================================

  /// Descarga una imagen de una URL y la sube a Cloudinary.
  /// Retorna la URL de Cloudinary o null si falla.
  Future<String?> downloadAndUpload(String imageUrl) async {
    try {
      // 1. Descargar la imagen
      final imageResponse = await http.get(Uri.parse(imageUrl));
      if (imageResponse.statusCode != 200) return null;

      // 2. Subir a Cloudinary
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
      );

      request.fields['upload_preset'] = _uploadPreset;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageResponse.bodyBytes,
          filename: 'auto_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

      var uploadResponse = await request.send();
      var responseData = await uploadResponse.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);

      if (uploadResponse.statusCode == 200) {
        var jsonResponse = jsonDecode(responseString);
        return jsonResponse['secure_url'] as String?;
      } else {
        debugPrint('Cloudinary upload error: $responseString');
        return null;
      }
    } catch (e) {
      debugPrint('Error in downloadAndUpload: $e');
      return null;
    }
  }

  // ===========================================================================
  // BATCH AUTO-ASSIGN
  // ===========================================================================

  /// Busca y asigna imágenes automáticamente a productos sin imagen.
  /// Retorna el número de productos actualizados exitosamente.
  Future<int> autoAssignImages({ProgressCallback? onProgress}) async {
    // 1. Obtener productos sin imagen y activos
    final snapshot = await FirebaseFirestore.instance
        .collection('productos')
        .where('enExistencia', isEqualTo: true)
        .get();

    final productsWithoutImage = snapshot.docs.where((doc) {
      final data = doc.data();
      final imageUrl = (data['imageUrl']?.toString() ?? '').trim();
      return imageUrl.isEmpty;
    }).toList();

    if (productsWithoutImage.isEmpty) return 0;

    int updated = 0;

    // 2. Procesar cada producto
    for (int i = 0; i < productsWithoutImage.length; i++) {
      final doc = productsWithoutImage[i];
      final data = doc.data();
      final name = (data['nombre'] ?? '').toString().trim();

      // Reportar progreso
      onProgress?.call(i + 1, productsWithoutImage.length, name, false);

      if (name.isEmpty) continue;

      // 3. Buscar imagen en Pixabay
      final pixabayUrl = await searchImage(name);
      if (pixabayUrl == null) {
        onProgress?.call(i + 1, productsWithoutImage.length, name, false);
        continue;
      }

      // 4. Descargar y subir a Cloudinary
      final cloudinaryUrl = await downloadAndUpload(pixabayUrl);
      if (cloudinaryUrl == null) {
        onProgress?.call(i + 1, productsWithoutImage.length, name, false);
        continue;
      }

      // 5. Actualizar Firestore
      try {
        await FirebaseFirestore.instance
            .collection('productos')
            .doc(doc.id)
            .update({'imageUrl': cloudinaryUrl});

        updated++;
        onProgress?.call(i + 1, productsWithoutImage.length, name, true);
      } catch (e) {
        debugPrint('Error updating Firestore for ${doc.id}: $e');
        onProgress?.call(i + 1, productsWithoutImage.length, name, false);
      }

      // Pequeña pausa para no saturar la API (200ms entre requests)
      await Future.delayed(const Duration(milliseconds: 200));
    }

    return updated;
  }
}

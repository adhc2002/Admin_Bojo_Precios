// lib/services/image_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class ImageService {
  // --- TUS DATOS DE CLOUDINARY AQUÍ ---
  // Reemplaza esto con tu "Cloud Name" de Cloudinary
  final String _cloudName = 'dts6ffc64'; 
  
  // Reemplaza esto con el nombre del preset "Unsigned" que creaste
  final String _uploadPreset = 'bojo_productos'; 

  final ImagePicker _picker = ImagePicker();

  // Función 1: Seleccionar la imagen de la PC
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery, // En Web/PC abre el explorador de archivos
        maxWidth: 800, // Achicamos la foto un poco para que cargue súper rápido
        imageQuality: 85,
      );
      return image;
    } catch (e) {
      debugPrint('Error al seleccionar imagen: $e');
      return null;
    }
  }

  // Función 2: Subir la imagen a Cloudinary y obtener el Link
  Future<String?> uploadImageToCloudinary(XFile imageFile) async {
    try {
      // Preparamos el camión de carga de Cloudinary
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
      );

      // Le decimos qué preset usar
      request.fields['upload_preset'] = _uploadPreset;

      // Metemos la foto en el camión (Funciona en Web y Móvil)
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          await imageFile.readAsBytes(),
          filename: imageFile.name,
        ),
      );

      // Mandamos el camión
      var response = await request.send();
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);

      // Si llegó bien, Cloudinary nos devuelve un montón de datos
      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(responseString);
        // ¡Extraemos el Link mágico de la imagen!
        return jsonResponse['secure_url']; 
      } else {
        debugPrint('Error de Cloudinary: $responseString');
        return null;
      }
    } catch (e) {
      debugPrint('Error al subir a Cloudinary: $e');
      return null;
    }
  }
}
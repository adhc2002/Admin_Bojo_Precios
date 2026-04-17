// lib/services/image_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class ImageService {

  final String _cloudName = 'dts6ffc64'; 
  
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

  Future<String?> uploadImageToCloudinary(XFile imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
      );

      request.fields['upload_preset'] = _uploadPreset;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          await imageFile.readAsBytes(),
          filename: imageFile.name,
        ),
      );

      var response = await request.send();
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);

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

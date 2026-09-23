import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'image_service_stub.dart';

ImageServiceBase createImageService() => ImageServiceNative();

class ImageServiceNative implements ImageServiceBase {
  final String _cloudName = 'dts6ffc64';
  final String _uploadPreset = 'bojo_productos';
  final ImagePicker _picker = ImagePicker();

  @override
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (image != null) {
        debugPrint('Native: Imagen seleccionada: ${image.name}');
      }
      return image;
    } catch (e) {
      debugPrint('Native: Error al seleccionar imagen: $e');
      return null;
    }
  }

  @override
  Future<String?> uploadImageToCloudinary(XFile imageFile) async {
    try {
      final Uint8List bytes = await imageFile.readAsBytes();
      debugPrint('Native: bytes leidos: ${bytes.length}');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
      );

      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: imageFile.name),
      );

      debugPrint('Native: enviando a Cloudinary...');
      var response = await request.send();
      var responseData = await response.stream.toBytes();
      var responseString = String.fromCharCodes(responseData);

      debugPrint('Native: status ${response.statusCode}');

      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(responseString);
        final url = jsonResponse['secure_url'];
        debugPrint('Native: URL obtenida: $url');
        return url;
      } else {
        debugPrint('Native: Error ${response.statusCode}: $responseString');
        return null;
      }
    } catch (e, stack) {
      debugPrint('Native: Error subiendo: $e');
      debugPrint('Native: Stack: $stack');
      return null;
    }
  }
}

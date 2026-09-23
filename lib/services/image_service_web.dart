import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'image_service_stub.dart';

ImageServiceBase createImageService() => ImageServiceWeb();

class ImageServiceWeb implements ImageServiceBase {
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
        debugPrint('Web: Imagen seleccionada: ${image.name}');
      }
      return image;
    } catch (e) {
      debugPrint('Web: Error al seleccionar imagen: $e');
      return null;
    }
  }

  @override
  Future<String?> uploadImageToCloudinary(XFile imageFile) async {
    try {
      final Uint8List bytes = await imageFile.readAsBytes();
      debugPrint('Web: bytes leidos: ${bytes.length}');

      final blob = html.Blob([bytes], 'image/png');
      final formData = html.FormData();
      formData.appendBlob('file', blob, imageFile.name);
      formData.append('upload_preset', _uploadPreset);

      debugPrint('Web: enviando a Cloudinary...');
      final request = await html.HttpRequest.request(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
        method: 'POST',
        sendData: formData,
        requestHeaders: {
          'X-Requested-With': 'XMLHttpRequest',
        },
      );

      debugPrint('Web: status ${request.status}');
      if (request.status == 200) {
        final jsonResponse = jsonDecode(request.responseText!);
        final url = jsonResponse['secure_url'];
        debugPrint('Web: URL obtenida: $url');
        return url;
      } else {
        debugPrint('Web: Error ${request.status}: ${request.responseText}');
        return null;
      }
    } catch (e, stack) {
      debugPrint('Web: Error subiendo: $e');
      debugPrint('Web: Stack: $stack');
      return null;
    }
  }
}

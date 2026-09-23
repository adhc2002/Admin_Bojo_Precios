import 'package:image_picker/image_picker.dart';

abstract class ImageServiceBase {
  Future<XFile?> pickImage();
  Future<String?> uploadImageToCloudinary(XFile imageFile);
}

ImageServiceBase createImageService() {
  throw UnsupportedError('No se puede crear ImageService en esta plataforma');
}

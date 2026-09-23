import 'package:image_picker/image_picker.dart';

import 'image_service_stub.dart'
    if (dart.library.html) 'image_service_web.dart'
    if (dart.library.io) 'image_service_native.dart';

class ImageService {
  final _service = createImageService();

  Future<XFile?> pickImage() => _service.pickImage();
  Future<String?> uploadImageToCloudinary(XFile imageFile) =>
      _service.uploadImageToCloudinary(imageFile);
}

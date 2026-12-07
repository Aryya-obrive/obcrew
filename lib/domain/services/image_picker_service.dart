import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Contract for image picking operations
abstract class ImagePickerService {
  Future<String?> pickFromCamera();
  Future<String?> pickFromGallery();
}

/// Production implementation using the official `image_picker` plugin
class DefaultImagePickerService implements ImagePickerService {
  final ImagePicker _picker;

  DefaultImagePickerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  @override
  Future<String?> pickFromCamera() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      return file?.path;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> pickFromGallery() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      return file?.path;
    } catch (_) {
      return null;
    }
  }
}

/// Dependency injection provider for `ImagePickerService`
final imagePickerServiceProvider = Provider<ImagePickerService>((ref) {
  return DefaultImagePickerService();
});


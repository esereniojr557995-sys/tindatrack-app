import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tindatrack/config/cloudinary_config.dart';

/// Picks a photo from the gallery and uploads it to Cloudinary.
/// The photo's https link is saved with the product in Firestore.
class ImageService {
  static final CloudinaryPublic _cloud =
      CloudinaryPublic(cloudinaryCloudName, cloudinaryUploadPreset, cache: false);
  static final ImagePicker _picker = ImagePicker();

  static bool get configured =>
      cloudinaryCloudName != 'YOUR_CLOUD_NAME' && cloudinaryUploadPreset != 'YOUR_UNSIGNED_PRESET';

  /// Returns the uploaded photo's URL, or null if the user cancelled.
  static Future<String?> pickAndUpload() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 80);
    if (x == null) return null;
    final res = await _cloud.uploadFile(
      CloudinaryFile.fromFile(x.path, resourceType: CloudinaryResourceType.Image),
    );
    return res.secureUrl;
  }
}
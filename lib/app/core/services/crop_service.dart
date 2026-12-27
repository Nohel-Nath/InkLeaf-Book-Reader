import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/utils/log.dart';

/// Opens the system cropping screen for a picked image.
class CropService {
  /// Largest side of the cropped result, in pixels.
  static const int _maxSide = 1024;

  /// Returns the cropped image (a JPEG), or null if the user cancelled or the
  /// crop failed.
  Future<XFile?> cropImage(
    XFile imageFile, {
    String title = 'Crop image',
    bool isSquare = false,
  }) async {
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: imageFile.path,
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        aspectRatio:
            isSquare ? const CropAspectRatio(ratioX: 1, ratioY: 1) : null,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 85,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: title,
            toolbarColor: brandPrimary,
            toolbarWidgetColor: surfaceWhite,
            statusBarLight: false,
            backgroundColor: inkPrimary,
            activeControlsWidgetColor: brandAccent,
            cropFrameColor: surfaceWhite,
            initAspectRatio: isSquare
                ? CropAspectRatioPreset.square
                : CropAspectRatioPreset.original,
            lockAspectRatio: isSquare,
            hideBottomControls: false,
          ),
          IOSUiSettings(
            title: title,
            aspectRatioLockEnabled: isSquare,
            resetAspectRatioEnabled: !isSquare,
            aspectRatioPickerButtonHidden: isSquare,
          ),
        ],
      );

      if (croppedFile != null) {
        return XFile(croppedFile.path);
      }
      return null;
    } catch (e) {
      Log.error('Crop error: $e');
      return null;
    }
  }

  /// Crop for a profile image: always a square.
  Future<XFile?> cropAvatar(XFile imageFile) {
    return cropImage(imageFile, title: 'Crop image', isSquare: true);
  }
}

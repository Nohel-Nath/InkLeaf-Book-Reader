import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// The camera cannot be used because the user has not allowed it (or it is
/// blocked on the device).
class CameraPermissionException implements Exception {
  const CameraPermissionException();

  @override
  String toString() => 'CameraPermissionException';
}

/// Picks a photo from the camera or the gallery, asking for the camera
/// permission first when it is needed. Gallery picking needs no permission.
class CameraService {
  final ImagePicker _picker = ImagePicker();

  /// Largest side of a picked image, in pixels. Profile photos never need
  /// more, and it keeps what we upload small.
  static const double _maxSide = 1600;

  /// Returns the picked image, or null if the user backed out.
  ///
  /// Throws [CameraPermissionException] when the camera was chosen but the
  /// permission was refused. If it was refused for good, the app settings are
  /// opened so the user can turn it on.
  Future<XFile?> pickImage(ImageSource source) async {
    if (source == ImageSource.camera) {
      var status = await Permission.camera.status;
      debugPrint('[Camera] permission status: $status');
      if (status.isDenied) {
        status = await Permission.camera.request();
        debugPrint('[Camera] permission after asking: $status');
      }
      if (status.isPermanentlyDenied) {
        // Android will not show the prompt again; only the settings can fix it.
        debugPrint('[Camera] permanently denied, opening app settings');
        await openAppSettings();
        throw const CameraPermissionException();
      }
      if (!status.isGranted) {
        throw const CameraPermissionException();
      }
    }

    return _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
    );
  }
}

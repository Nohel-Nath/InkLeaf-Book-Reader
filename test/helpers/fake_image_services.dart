import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:inkleaf/app/core/services/camera_service.dart';
import 'package:inkleaf/app/core/services/crop_service.dart';

/// A real 1x1 PNG, small enough to hand around as "a photo".
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Stands in for the camera and gallery so no plugin is called.
class FakeCameraService extends CameraService {
  /// What the user "picks". Null means they backed out.
  XFile? result = XFile.fromData(tinyPng, name: 'photo.jpg');

  /// Thrown instead of picking, e.g. [CameraPermissionException].
  Object? error;

  final List<ImageSource> requested = [];

  @override
  Future<XFile?> pickImage(ImageSource source) async {
    requested.add(source);
    final failure = error;
    if (failure != null) throw failure;
    return result;
  }
}

/// Stands in for the cropping screen.
class FakeCropService extends CropService {
  /// What the user "crops". Null means they cancelled.
  XFile? result = XFile.fromData(tinyPng, name: 'cropped.jpg');

  int calls = 0;

  @override
  Future<XFile?> cropAvatar(XFile imageFile) async {
    calls++;
    return result;
  }
}

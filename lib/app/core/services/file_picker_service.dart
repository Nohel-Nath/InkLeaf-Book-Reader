import 'package:file_picker/file_picker.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';

/// Lets the user choose a PDF from the device. No permission is needed: the
/// system file picker hands over only the file that was chosen.
class FilePickerService {
  /// Returns the chosen PDF, or null if the user backed out or the file
  /// could not be reached on disk.
  Future<PickedDocument?> pickPdf() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return null;

    final path = file.path;
    final size = await file.length();
    if (path == null || size == null) return null;

    return PickedDocument(name: file.name, path: path, sizeBytes: size);
  }
}

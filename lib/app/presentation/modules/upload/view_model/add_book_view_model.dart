import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/core/services/file_picker_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/utils/file_size_format.dart';
import 'package:inkleaf/app/utils/validators.dart';

class AddBookViewModel extends ViewModel {
  final FilePickerService _filePicker = getIt<FilePickerService>();
  final BookUploadService _uploads = getIt<BookUploadService>();

  final TextEditingController title = TextEditingController();

  /// The PDF the reader chose, or null until they choose one.
  late final MutableState<PickedDocument?> file =
      createMutableState<PickedDocument?>(initialValue: null);

  late final MutableState<String?> fileError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> titleError =
      createMutableState<String?>(initialValue: null);

  /// Message for a failure that does not belong under a field. The screen
  /// shows it in a snackbar.
  String? errorMessage;

  /// What the file box says under the file name.
  String get fileHint {
    final chosen = file.value;
    return chosen == null
        ? 'PDF only, up to 50 MB'
        : '${formatFileSize(chosen.sizeBytes)}, ready to upload';
  }

  /// Opens the file picker. A file that cannot be used (for example one over
  /// 50 MB) is not kept; the reason shows under the file box instead.
  Future<void> chooseFile() async {
    final PickedDocument? picked;
    try {
      picked = await _filePicker.pickPdf();
    } on Exception {
      fileError.value = 'That file could not be opened. Please try another.';
      return;
    }
    if (picked == null) return;

    final problem = Validators.pdfFile(
      name: picked.name,
      sizeBytes: picked.sizeBytes,
    );
    file.value = problem == null ? picked : null;
    fileError.value = problem;
  }

  /// Shows a message under every field that is not valid. Returns true when
  /// everything is fine.
  bool validate() {
    fileError.value = file.value == null ? 'Choose the book PDF first' : null;
    titleError.value = Validators.bookTitle(title.text.trim());
    return fileError.value == null && titleError.value == null;
  }

  /// Starts the upload, which carries on in the background. Returns true when
  /// it started; otherwise the reason is under a field or in [errorMessage].
  bool startUpload() {
    errorMessage = null;
    if (!validate()) return false;

    final chosen = file.value!;
    final started = _uploads.start(
      BookUploadDraft(
        title: title.text,
        fileName: chosen.name,
        filePath: chosen.path,
        fileSizeBytes: chosen.sizeBytes,
      ),
    );
    if (!started) {
      errorMessage =
          'Another book is still uploading. Please wait until it is done.';
    }
    return started;
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }
}

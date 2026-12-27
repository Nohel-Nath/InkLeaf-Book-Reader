import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';

/// A book upload as the app currently sees it: what is being uploaded and how
/// far it has got.
class UploadSession {
  final BookUploadDraft draft;
  final BookUploadProgress progress;

  const UploadSession(this.draft, this.progress);
}

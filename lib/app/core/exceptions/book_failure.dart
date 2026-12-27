import 'package:smart_book_reader/smart_book_reader.dart';

enum BookFailureType {
  invalidTitle,
  invalidDetails,
  invalidFile,
  fileTooLarge,
  notAllowed,
  notFound,
  fileNotDeleted,
  notSignedIn,
  network,
  serverError,
  unknown,
}

/// A problem loading or uploading the reader's books, already classified so the
/// presentation layer can pick a clear message without knowing about
/// Supabase.
class BookFailure extends BaseException {
  final BookFailureType type;

  const BookFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'BookFailure: $type ${message ?? ''}'.trim();
}

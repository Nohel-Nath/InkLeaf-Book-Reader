import 'package:smart_book_reader/smart_book_reader.dart';

enum ClassicBookFailureType {
  invalidTitle,
  invalidAuthor,
  invalidYear,
  invalidEdition,
  invalidPublisher,
  invalidPublicationYear,
  invalidFile,
  fileTooLarge,
  notSignedIn,
  notAllowed,
  notFound,
  fileNotDeleted,
  network,
  serverError,
  unknown,
}

/// A problem adding a classic book, already classified so the presentation
/// layer can pick a clear message without knowing about Supabase.
class ClassicBookFailure extends BaseException {
  final ClassicBookFailureType type;

  const ClassicBookFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'ClassicBookFailure: $type ${message ?? ''}'.trim();
}

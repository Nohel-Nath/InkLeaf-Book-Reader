import 'package:smart_book_reader/smart_book_reader.dart';

enum ReaderFailureType {
  notSignedIn,
  notAvailable,
  network,
  serverError,
  downloadFailed,
  diskFull,
  invalidPdf,
  unknown,
}

/// A problem opening a book, already classified so the presentation layer can
/// pick a clear message without knowing about Supabase or the network.
class ReaderFailure extends BaseException {
  final ReaderFailureType type;

  const ReaderFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'ReaderFailure: $type ${message ?? ''}'.trim();
}

import 'package:smart_book_reader/smart_book_reader.dart';

enum BookmarkFailureType {
  notSignedIn,
  notAllowed,
  alreadyBookmarked,
  network,
  serverError,
  unknown,
}

/// A problem loading, adding or removing a bookmark, already classified so the
/// presentation layer can pick a clear message without knowing about Supabase
/// or the network.
class BookmarkFailure extends BaseException {
  final BookmarkFailureType type;

  const BookmarkFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'BookmarkFailure: $type ${message ?? ''}'.trim();
}

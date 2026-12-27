import 'package:inkleaf/app/domain/entities/book_visibility.dart';

/// What the Reader needs to know about a book it is about to open.
class ReaderBook {
  final String id;
  final String title;

  /// Where the PDF is in storage.
  final String filePath;

  /// The size of the PDF in bytes, when known. Used to check a cached copy.
  final int? fileSizeBytes;

  /// Who can see the book. A protected book asks for the reader's password
  /// every time it is opened.
  final BookVisibility visibility;

  const ReaderBook({
    required this.id,
    required this.title,
    required this.filePath,
    this.fileSizeBytes,
    this.visibility = BookVisibility.private,
  });

  bool get isProtected => visibility == BookVisibility.protected;
}
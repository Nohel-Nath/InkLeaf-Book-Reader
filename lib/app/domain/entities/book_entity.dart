import 'package:inkleaf/app/domain/entities/book_visibility.dart';

/// A book as the reader's shelf lists it: either one of their own uploads or
/// a free classic added by the admin.
class BookEntity {
  final String id;
  final String title;
  final BookVisibility visibility;

  /// True for a free classic added by the admin, false for the reader's own
  /// book or notes.
  final bool isClassic;

  /// Still being prepared after upload, so it cannot be opened yet.
  final bool isProcessing;

  /// Null until the pages have been counted.
  final int? pageCount;

  /// The page this reader last stopped on, or null if they have not opened
  /// the book. Progress is the reader's own, even for a shared classic.
  final int? currentPage;

  /// Whether this reader reached the last page.
  final bool isFinished;

  /// When the book was uploaded or added.
  final DateTime? createdAt;

  /// When this reader last read the book, or null if they never have.
  final DateTime? lastReadAt;

  /// Why the admin turned down the last request to share this book, or null.
  /// Set on a private book it means "Not approved".
  final String? rejectReason;

  /// Whether the admin added this book to Classic books (as a new classic
  /// made from it). The book itself stays private.
  final bool isAddedAsClassic;

  const BookEntity({
    required this.id,
    required this.title,
    required this.visibility,
    this.isClassic = false,
    this.isProcessing = false,
    this.pageCount,
    this.currentPage,
    this.isFinished = false,
    this.createdAt,
    this.lastReadAt,
    this.rejectReason,
    this.isAddedAsClassic = false,
  });
}

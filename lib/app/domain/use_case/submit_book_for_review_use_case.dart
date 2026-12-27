import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// What the reader is sharing in Explore.
///
/// [notes] and [writing] are the reader's own work. [other] is a published
/// book: the reader must then say which one, so the admin can check its
/// copyright.
enum SharedWorkKind {
  notes('notes'),
  writing('writing'),
  other('book');

  /// The value stored in the `books.kind` column.
  final String value;

  const SharedWorkKind(this.value);
}

/// Sends one of the reader's private books to the admin for review. The
/// description is trimmed and left out when empty. For [SharedWorkKind.other]
/// the book's details are required and checked here.
class SubmitBookForReviewUseCase {
  final BookRepository _repository;

  const SubmitBookForReviewUseCase(this._repository);

  /// Longest edition and publisher text accepted.
  static const int maxDetailLength = 200;

  Future<Result<void>> call({
    required String id,
    required SharedWorkKind kind,
    String? description,
    String title = '',
    String author = '',
    String edition = '',
    String publisher = '',
    String publicationYear = '',
  }) {
    final text = description?.trim();
    final cleanDescription = text == null || text.isEmpty ? null : text;

    if (kind != SharedWorkKind.other) {
      return _repository.submitForReview(
        id: id,
        kind: kind.value,
        description: cleanDescription,
      );
    }

    final cleanTitle = _tidy(title);
    final cleanAuthor = _tidy(author);
    final cleanEdition = _tidy(edition);
    final cleanPublisher = _tidy(publisher);
    final cleanYear = publicationYear.trim();

    final problem = firstProblem(
      title: cleanTitle,
      author: cleanAuthor,
      edition: cleanEdition,
      publisher: cleanPublisher,
      publicationYear: cleanYear,
    );
    if (problem != null) {
      return Future.value(
        Result.error(
          BookFailure(BookFailureType.invalidDetails, message: problem),
        ),
      );
    }

    return _repository.submitForReview(
      id: id,
      kind: kind.value,
      description: cleanDescription,
      details: PublishedBookDetails(
        title: cleanTitle,
        author: cleanAuthor,
        edition: cleanEdition,
        publisher: cleanPublisher.isEmpty ? null : cleanPublisher,
        publicationYear: cleanYear.isEmpty ? null : int.parse(cleanYear),
      ),
    );
  }

  /// The checks for each field of a published book, in the order they are
  /// shown. Public so the form can show the same message under the field.
  static String? titleProblem(String value) => Validators.bookTitle(value);

  static String? authorProblem(String value) => Validators.author(value);

  static String? editionProblem(String value) {
    if (value.isEmpty) return 'Say which edition or translation this is';
    if (value.runes.length > maxDetailLength) {
      return 'Keep this to $maxDetailLength characters or fewer';
    }
    return null;
  }

  static String? publisherProblem(String value) {
    if (value.runes.length > maxDetailLength) {
      return 'Publisher must be $maxDetailLength characters or fewer';
    }
    return null;
  }

  /// Optional: empty is fine, otherwise a year from 1 up to this year.
  static String? yearProblem(String value) {
    if (value.isEmpty) return null;
    return Validators.firstPublishedYear(value);
  }

  static String? firstProblem({
    required String title,
    required String author,
    required String edition,
    required String publisher,
    required String publicationYear,
  }) {
    return titleProblem(title) ??
        authorProblem(author) ??
        editionProblem(edition) ??
        publisherProblem(publisher) ??
        yearProblem(publicationYear);
  }

  static String _tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
}

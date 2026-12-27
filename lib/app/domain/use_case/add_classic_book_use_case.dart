import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Publishes a classic book to Explore. The text fields are cleaned up
/// (extra spaces removed) and every input is checked here, so a book is
/// always saved the same way whoever calls this.
///
/// The PDF is either a [file] chosen on this device, or the file of a
/// reader's submitted book ([copyFromBookId]), which is copied so the
/// original stays as it was.
class AddClassicBookUseCase {
  final ClassicBookRepository _repository;

  const AddClassicBookUseCase(this._repository);

  Future<Result<ClassicBookEntity>> call({
    required String title,
    required String author,
    required String firstPublished,
    required FreeReason freeReason,
    PickedDocument? file,
    String? copyFromBookId,
    String edition = '',
    String publisher = '',
    String publicationYear = '',
  }) async {
    final cleanTitle = _tidy(title);
    final cleanAuthor = _tidy(author);
    final cleanYear = firstPublished.trim();
    final cleanEdition = _tidy(edition);
    final cleanPublisher = _tidy(publisher);
    final cleanPublicationYear = publicationYear.trim();

    final failure = _firstProblem([
      (ClassicBookFailureType.invalidFile, _fileProblem(file, copyFromBookId)),
      (ClassicBookFailureType.invalidTitle, Validators.bookTitle(cleanTitle)),
      (ClassicBookFailureType.invalidAuthor, Validators.author(cleanAuthor)),
      (
        ClassicBookFailureType.invalidYear,
        Validators.firstPublishedYear(cleanYear),
      ),
      (
        ClassicBookFailureType.invalidEdition,
        cleanEdition.runes.length > 200
            ? 'Edition must be 200 characters or fewer'
            : null,
      ),
      (
        ClassicBookFailureType.invalidPublisher,
        cleanPublisher.runes.length > 200
            ? 'Publisher must be 200 characters or fewer'
            : null,
      ),
      (
        ClassicBookFailureType.invalidPublicationYear,
        cleanPublicationYear.isEmpty
            ? null
            : Validators.firstPublishedYear(cleanPublicationYear),
      ),
    ]);
    if (failure != null) return Result.error(failure);

    return _repository.addClassicBook(
      ClassicBookDraft(
        title: cleanTitle,
        author: cleanAuthor,
        firstPublished: int.parse(cleanYear),
        freeReason: freeReason,
        edition: cleanEdition.isEmpty ? null : cleanEdition,
        publisher: cleanPublisher.isEmpty ? null : cleanPublisher,
        publicationYear: cleanPublicationYear.isEmpty
            ? null
            : int.parse(cleanPublicationYear),
        filePath: file?.path ?? '',
        fileSizeBytes: file?.sizeBytes ?? 0,
        // A file chosen on this device wins over the submitted one.
        copyFromBookId: file == null ? copyFromBookId : null,
      ),
    );
  }

  /// A file chosen on this device must be a good PDF. With no file, the
  /// PDF has to come from a submitted book instead.
  static String? _fileProblem(PickedDocument? file, String? copyFromBookId) {
    if (file != null) {
      return Validators.pdfFile(name: file.name, sizeBytes: file.sizeBytes);
    }
    return copyFromBookId == null ? 'Choose the book PDF first' : null;
  }

  static String _tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static ClassicBookFailure? _firstProblem(
    List<(ClassicBookFailureType, String?)> checks,
  ) {
    for (final (type, problem) in checks) {
      if (problem != null) return ClassicBookFailure(type, message: problem);
    }
    return null;
  }
}

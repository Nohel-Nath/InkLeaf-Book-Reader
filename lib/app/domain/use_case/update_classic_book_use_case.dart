import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Saves new details for a classic book. The text fields are cleaned up
/// (extra spaces removed) and checked here, the same way as when a book is
/// first added.
class UpdateClassicBookUseCase {
  final ClassicBookRepository _repository;

  const UpdateClassicBookUseCase(this._repository);

  Future<Result<ClassicBookEntity>> call({
    required String id,
    required String title,
    required String author,
    required String firstPublished,
    required FreeReason freeReason,
  }) async {
    final cleanTitle = _tidy(title);
    final cleanAuthor = _tidy(author);
    final cleanYear = firstPublished.trim();

    final failure = _firstProblem([
      (ClassicBookFailureType.invalidTitle, Validators.bookTitle(cleanTitle)),
      (ClassicBookFailureType.invalidAuthor, Validators.author(cleanAuthor)),
      (
        ClassicBookFailureType.invalidYear,
        Validators.firstPublishedYear(cleanYear),
      ),
    ]);
    if (failure != null) return Result.error(failure);

    return _repository.updateClassicBook(
      ClassicBookUpdate(
        id: id,
        title: cleanTitle,
        author: cleanAuthor,
        firstPublished: int.parse(cleanYear),
        freeReason: freeReason,
      ),
    );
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

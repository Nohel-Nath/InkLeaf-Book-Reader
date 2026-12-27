import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/services/file_picker_service.dart';
import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';

/// An in-memory [ClassicBookRepository] so tests never touch Supabase.
class FakeClassicBookRepository implements ClassicBookRepository {
  /// When set, publishing fails with this instead of succeeding.
  Result<ClassicBookEntity>? failure;

  /// When set, listing, updating and deleting fail with this error.
  Exception? manageFailure;

  /// Every draft that actually reached the repository, in order.
  final List<ClassicBookDraft> published = [];

  /// Every update that actually reached the repository, in order.
  final List<ClassicBookUpdate> updates = [];

  /// The ids of the books that were deleted, in order.
  final List<String> deleted = [];

  /// The classic books "stored". Publishing adds to it.
  final List<ClassicBookEntity> books = [];

  /// What the live count reports.
  int liveCount = 0;

  @override
  Future<Result<ClassicBookEntity>> addClassicBook(
    ClassicBookDraft draft,
  ) async {
    published.add(draft);
    final error = failure;
    if (error != null) return error;
    final book = ClassicBookEntity(
      id: 'book-${published.length}',
      title: draft.title,
      author: draft.author,
      firstPublished: draft.firstPublished,
      freeReason: draft.freeReason,
      fileSizeBytes: draft.fileSizeBytes,
    );
    books.insert(0, book);
    return Result.ok(book);
  }

  @override
  Future<Result<int>> getLiveClassicCount() async => Result.ok(liveCount);

  @override
  Future<Result<List<ClassicBookEntity>>> getClassicBooks() async {
    final error = manageFailure;
    if (error != null) return Result.error(error);
    return Result.ok(List.of(books));
  }

  @override
  Future<Result<ClassicBookEntity>> updateClassicBook(
    ClassicBookUpdate update,
  ) async {
    updates.add(update);
    final error = manageFailure;
    if (error != null) return Result.error(error);
    final index = books.indexWhere((b) => b.id == update.id);
    if (index < 0) {
      return const Result.error(
        ClassicBookFailure(ClassicBookFailureType.notFound),
      );
    }
    final saved = ClassicBookEntity(
      id: update.id,
      title: update.title,
      author: update.author,
      firstPublished: update.firstPublished,
      freeReason: update.freeReason,
      fileSizeBytes: books[index].fileSizeBytes,
    );
    books[index] = saved;
    return Result.ok(saved);
  }

  @override
  Future<Result<void>> deleteClassicBook(String id) async {
    deleted.add(id);
    final error = manageFailure;
    if (error != null) return Result.error(error);
    final before = books.length;
    books.removeWhere((b) => b.id == id);
    if (books.length == before) {
      return const Result.error(
        ClassicBookFailure(ClassicBookFailureType.notFound),
      );
    }
    return const Result.ok(null);
  }
}

/// Stands in for the system file picker so no plugin is called.
class FakeFilePickerService extends FilePickerService {
  /// What the user "picks". Null means they backed out.
  PickedDocument? result;

  @override
  Future<PickedDocument?> pickPdf() async => result;
}

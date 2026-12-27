import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/entities/published_book_details.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';

/// An in-memory [BookRepository] so tests never touch Supabase.
class FakeBookRepository implements BookRepository {
  /// The reader's own books, newest first.
  final List<BookEntity> mine = [];

  /// The admin's classics, newest first.
  final List<BookEntity> classics = [];

  /// Everything the reader has uploaded, for My Library.
  final List<BookEntity> library = [];

  /// When set, loading the library fails with this.
  Exception? libraryFailure;

  /// When set, loading the reader's own books fails with this.
  Exception? mineFailure;

  /// When set, loading the classics fails with this.
  Exception? classicsFailure;

  /// When set, renaming and deleting fail with this.
  Exception? manageFailure;

  /// Every rename that reached the repository, as (id, title).
  final List<(String, String)> renamed = [];

  /// The ids of the books that were deleted, in order.
  final List<String> deleted = [];

  /// The limits the repository was asked for, in order.
  final List<int> mineLimits = [];
  final List<int> classicLimits = [];

  @override
  Future<Result<void>> renameBook({
    required String id,
    required String title,
  }) async {
    renamed.add((id, title));
    final error = manageFailure;
    if (error != null) return Result.error(error);
    return const Result.ok(null);
  }

  /// Every protection change that reached the repository, as (id, protected).
  final List<(String, bool)> protectionChanges = [];

  @override
  Future<Result<void>> setProtected({
    required String id,
    required bool isProtected,
  }) async {
    protectionChanges.add((id, isProtected));
    final error = manageFailure;
    if (error != null) return Result.error(error);
    return const Result.ok(null);
  }

  /// Every request sent for review, as (id, kind, description).
  final List<(String, String, String?)> submissions = [];

  /// The ids of the books whose sharing was stopped.
  final List<String> stoppedSharing = [];

  /// The details sent with each request for a published book ("Other").
  final List<PublishedBookDetails> publishedDetails = [];

  @override
  Future<Result<void>> submitForReview({
    required String id,
    required String kind,
    required String? description,
    PublishedBookDetails? details,
  }) async {
    submissions.add((id, kind, description));
    if (details != null) publishedDetails.add(details);
    final error = manageFailure;
    if (error != null) return Result.error(error);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> stopSharing(String id) async {
    stoppedSharing.add(id);
    final error = manageFailure;
    if (error != null) return Result.error(error);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> deleteBook(String id) async {
    deleted.add(id);
    final error = manageFailure;
    if (error != null) return Result.error(error);
    library.removeWhere((b) => b.id == id);
    return const Result.ok(null);
  }

  @override
  Future<Result<List<BookEntity>>> getMyBooks() async {
    final error = libraryFailure;
    if (error != null) return Result.error(error);
    return Result.ok(List.of(library));
  }

  @override
  Future<Result<List<BookEntity>>> getMyRecentBooks({
    required int limit,
  }) async {
    mineLimits.add(limit);
    final error = mineFailure;
    if (error != null) return Result.error(error);
    return Result.ok(mine.take(limit).toList());
  }

  @override
  Future<Result<List<BookEntity>>> getRecentClassicBooks({
    required int limit,
  }) async {
    classicLimits.add(limit);
    final error = classicsFailure;
    if (error != null) return Result.error(error);
    return Result.ok(classics.take(limit).toList());
  }
}

/// [count] books titled "[prefix] 1", "[prefix] 2", ... newest first.
List<BookEntity> fakeBooks(
  String prefix,
  int count, {
  bool isClassic = false,
}) {
  return [
    for (var i = 1; i <= count; i++)
      BookEntity(
        id: '$prefix-$i',
        title: '$prefix $i',
        visibility: isClassic ? BookVisibility.public : BookVisibility.private,
        isClassic: isClassic,
      ),
  ];
}

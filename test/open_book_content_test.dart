import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/reader_failure.dart';
import 'package:inkleaf/app/domain/entities/book_content_progress.dart';
import 'package:inkleaf/app/domain/entities/book_file_progress.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/entities/reader_book.dart';
import 'package:inkleaf/app/domain/repository/book_file_repository.dart';
import 'package:inkleaf/app/domain/repository/reader_repository.dart';
import 'package:inkleaf/app/domain/use_case/open_book_content_use_case.dart';

const _book = ReaderBook(
  id: 'b1',
  title: 'Pather Panchali',
  filePath: 'u/b1.pdf',
  fileSizeBytes: 100,
);

class _FakeReaderRepository implements ReaderRepository {
  Result<ReaderBook> result = const Result.ok(_book);

  @override
  Future<Result<ReaderBook>> getReadableBook(String id) async => result;
}

class _FakeBookFileRepository implements BookFileRepository {
  List<BookFileProgress> events = const [];
  final List<String> deleted = [];

  @override
  Stream<BookFileProgress> ensureLocalFile(ReaderBook book) =>
      Stream.fromIterable(events);

  @override
  Future<void> deleteLocalFile(String bookId) async => deleted.add(bookId);
}

void main() {
  late _FakeReaderRepository books;
  late _FakeBookFileRepository files;
  late OpenBookContentUseCase useCase;

  setUp(() {
    books = _FakeReaderRepository();
    files = _FakeBookFileRepository();
    useCase = OpenBookContentUseCase(books, files);
  });

  test('a first open reports the download and ends ready', () async {
    files.events = const [
      BookFileProgress.checking(),
      BookFileProgress.downloading(10, 100),
      BookFileProgress.downloading(100, 100),
      BookFileProgress.ready('/cache/b1.pdf'),
    ];

    final events = await useCase('b1').toList();

    expect(events.map((e) => e.stage), [
      BookContentStage.loadingBook,
      BookContentStage.downloading,
      BookContentStage.downloading,
      BookContentStage.ready,
    ]);
    expect(events[1].fraction, 0.1);
    expect(events.last.localPath, '/cache/b1.pdf');
    expect(events.last.book?.title, 'Pather Panchali');
  });

  test('a cached book goes straight to ready', () async {
    files.events = const [
      BookFileProgress.checking(),
      BookFileProgress.ready('/cache/b1.pdf'),
    ];

    final events = await useCase('b1').toList();

    expect(events.map((e) => e.stage), [
      BookContentStage.loadingBook,
      BookContentStage.ready,
    ]);
  });

  test('a book that is not available fails and its cache is removed',
          () async {
        books.result = const Result.error(
          ReaderFailure(ReaderFailureType.notAvailable),
        );

        final events = await useCase('b1').toList();

        expect(events.last.stage, BookContentStage.failed);
        expect(files.deleted, ['b1']);
      });

  test('a network failure on the book keeps the cache', () async {
    books.result = const Result.error(
      ReaderFailure(ReaderFailureType.network),
    );

    final events = await useCase('b1').toList();

    expect(events.last.stage, BookContentStage.failed);
    expect(files.deleted, isEmpty);
  });

  test('a protected book stops at locked and touches no file', () async {
    books.result = const Result.ok(
      ReaderBook(
        id: 'b1',
        title: 'Pather Panchali',
        filePath: 'u/b1.pdf',
        visibility: BookVisibility.protected,
      ),
    );
    files.events = const [BookFileProgress.ready('/cache/b1.pdf')];

    final events = await useCase('b1').toList();

    expect(events.map((e) => e.stage), [
      BookContentStage.loadingBook,
      BookContentStage.locked,
    ]);
    expect(events.last.localPath, isNull);
  });

  test('a protected book opens once it is unlocked', () async {
    books.result = const Result.ok(
      ReaderBook(
        id: 'b1',
        title: 'Pather Panchali',
        filePath: 'u/b1.pdf',
        visibility: BookVisibility.protected,
      ),
    );
    files.events = const [
      BookFileProgress.checking(),
      BookFileProgress.ready('/cache/b1.pdf'),
    ];

    final events = await useCase('b1', isUnlocked: true).toList();

    expect(events.last.stage, BookContentStage.ready);
  });

  test('a failed download is reported with the book', () async {
    files.events = const [
      BookFileProgress.checking(),
      BookFileProgress.failed(ReaderFailure(ReaderFailureType.diskFull)),
    ];

    final events = await useCase('b1').toList();

    expect(events.last.stage, BookContentStage.failed);
    expect(events.last.book?.id, 'b1');
    expect(
      (events.last.failure! as ReaderFailure).type,
      ReaderFailureType.diskFull,
    );
  });
}
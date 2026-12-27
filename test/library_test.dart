import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/presentation/modules/library/model/library_sort.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/library_view_model.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_book_repository.dart';

BookEntity _book(
  String id,
  String title, {
  BookVisibility visibility = BookVisibility.private,
  int? createdDay,
  int? readDay,
}) {
  return BookEntity(
    id: id,
    title: title,
    visibility: visibility,
    createdAt: createdDay == null ? null : DateTime(2026, 1, createdDay),
    lastReadAt: readDay == null ? null : DateTime(2026, 1, readDay),
  );
}

void main() {
  late FakeBookRepository repository;
  late LibraryViewModel vm;

  setUp(() async {
    repository = FakeBookRepository()
      ..library.addAll([
        _book('b1', 'Microeconomics', createdDay: 3, readDay: 10),
        _book(
          'b2',
          'Flutter Notes',
          visibility: BookVisibility.public,
          createdDay: 2,
          readDay: 12,
        ),
        _book(
          'b3',
          'Thesis Draft',
          visibility: BookVisibility.inReview,
          createdDay: 5,
        ),
        _book('b4', 'Algebra', createdDay: 1),
      ]);
    await setUpDiWithFakeAuth(
      FakeAuthRepository()..session = true,
      books: repository,
    );
    vm = LibraryViewModel();
  });

  tearDown(() async {
    vm.dispose();
    await getIt.reset();
  });

  List<String> titles() => vm.visibleBooks(vm.lastBooks!).map((b) => b.title).toList();

  test('loads every book the reader has uploaded', () async {
    await vm.load();

    expect(vm.books.error, isNull);
    expect(vm.lastBooks, hasLength(4));
  });

  test('the title line counts books, public and in review', () async {
    expect(vm.summary, isNull);

    await vm.load();

    expect(vm.summary, '4 books, 1 public, 1 in review');
  });

  test('the title line leaves out counts that are zero', () async {
    repository.library
      ..clear()
      ..add(_book('b1', 'Only book', createdDay: 1));

    await vm.load();

    expect(vm.summary, '1 book');
  });

  test('recently read: read books by last read, the rest by upload', () async {
    await vm.load();

    expect(titles(), [
      'Flutter Notes',
      'Microeconomics',
      'Thesis Draft',
      'Algebra',
    ]);
  });

  test('recently uploaded: newest upload first', () async {
    await vm.load();
    vm.selectSort(LibrarySort.recentlyUploaded);

    expect(titles(), [
      'Thesis Draft',
      'Microeconomics',
      'Flutter Notes',
      'Algebra',
    ]);
  });

  test('title A to Z', () async {
    await vm.load();
    vm.selectSort(LibrarySort.title);

    expect(titles(), [
      'Algebra',
      'Flutter Notes',
      'Microeconomics',
      'Thesis Draft',
    ]);
  });

  test('search matches part of a title, ignoring case', () async {
    await vm.load();

    vm.search('  NOTES ');
    expect(titles(), ['Flutter Notes']);

    vm.search('zzz');
    expect(titles(), isEmpty);

    vm.search('');
    expect(titles(), hasLength(4));
  });

  test('search keeps the chosen order', () async {
    await vm.load();
    vm.selectSort(LibrarySort.title);

    vm.search('o');

    expect(titles(), ['Flutter Notes', 'Microeconomics']);
  });

  test('a reader with no books gets an empty list, not an error', () async {
    repository.library.clear();

    await vm.load();

    expect(vm.books.error, isNull);
    expect(vm.lastBooks, isEmpty);
    expect(vm.summary, '0 books');
  });

  test('a failed load is reported and can be retried', () async {
    repository.libraryFailure = const BookFailure(BookFailureType.network);
    await vm.load();

    expect(vm.books.error, isNotNull);
    expect(vm.loadErrorMessage, contains('internet'));

    repository.libraryFailure = null;
    await vm.load();
    expect(vm.books.error, isNull);
    expect(vm.lastBooks, hasLength(4));
  });
}

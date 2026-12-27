import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/use_case/get_recent_books_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/view_model/home_view_model.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_book_repository.dart';
import 'helpers/fake_profile_repository.dart';

List<String> _titles(Result<List<BookEntity>> result) {
  return (result as Ok<List<BookEntity>>).value.map((b) => b.title).toList();
}

void main() {
  late FakeBookRepository repository;

  setUp(() {
    repository = FakeBookRepository();
  });

  group('GetRecentBooksUseCase', () {
    late GetRecentBooksUseCase useCase;

    setUp(() => useCase = GetRecentBooksUseCase(repository));

    test('7 or more own books: only the 5 newest, no classics needed', () async {
      repository.mine.addAll(fakeBooks('Mine', 7));
      repository.classics.addAll(fakeBooks('Classic', 5, isClassic: true));

      final result = await useCase();

      expect(_titles(result), ['Mine 1', 'Mine 2', 'Mine 3', 'Mine 4', 'Mine 5']);
      expect(repository.classicLimits, isEmpty);
    });

    test('exactly 5 own books: they fill the shelf', () async {
      repository.mine.addAll(fakeBooks('Mine', 5));
      repository.classics.addAll(fakeBooks('Classic', 5, isClassic: true));

      final result = await useCase();

      expect(_titles(result), hasLength(5));
      expect(repository.classicLimits, isEmpty);
    });

    test('2 own books: those 2 first, then the 3 newest classics', () async {
      repository.mine.addAll(fakeBooks('Mine', 2));
      repository.classics.addAll(fakeBooks('Classic', 5, isClassic: true));

      final result = await useCase();

      expect(_titles(result), [
        'Mine 1',
        'Mine 2',
        'Classic 1',
        'Classic 2',
        'Classic 3',
      ]);
      expect(repository.classicLimits, [3]);
    });

    test('no own books: the 5 newest classics', () async {
      repository.classics.addAll(fakeBooks('Classic', 8, isClassic: true));

      final result = await useCase();

      expect(_titles(result), [
        'Classic 1',
        'Classic 2',
        'Classic 3',
        'Classic 4',
        'Classic 5',
      ]);
      expect(repository.classicLimits, [5]);
    });

    test('fewer classics than places: shows what there is', () async {
      repository.mine.addAll(fakeBooks('Mine', 1));
      repository.classics.addAll(fakeBooks('Classic', 2, isClassic: true));

      final result = await useCase();

      expect(_titles(result), ['Mine 1', 'Classic 1', 'Classic 2']);
    });

    test('nothing from either source: an empty list', () async {
      final result = await useCase();

      expect(result is Ok<List<BookEntity>>, isTrue);
      expect(_titles(result), isEmpty);
    });

    test('a failure loading either source is reported', () async {
      repository.mineFailure = const BookFailure(BookFailureType.network);
      expect(await useCase() is Error<List<BookEntity>>, isTrue);

      repository.mineFailure = null;
      repository.classicsFailure = const BookFailure(BookFailureType.network);
      expect(await useCase() is Error<List<BookEntity>>, isTrue);
    });
  });

  group('HomeViewModel', () {
    late FakeAuthRepository auth;
    late FakeProfileRepository profile;
    late HomeViewModel vm;

    setUp(() async {
      auth = FakeAuthRepository()..session = true;
      profile = FakeProfileRepository();
      await setUpDiWithFakeAuth(auth, profile: profile, books: repository);
      vm = HomeViewModel();
    });

    tearDown(() async {
      vm.dispose();
      await getIt.reset();
    });

    test('shows own books first, marked apart from classics', () async {
      repository.mine.addAll(fakeBooks('Mine', 2));
      repository.classics.addAll(fakeBooks('Classic', 5, isClassic: true));

      await vm.load();

      final books = vm.books.value!;
      expect(books.map((b) => b.title), [
        'Mine 1',
        'Mine 2',
        'Classic 1',
        'Classic 2',
        'Classic 3',
      ]);
      expect(books.map((b) => b.isClassic), [false, false, true, true, true]);
    });

    test('an empty shelf is an empty list, not an error', () async {
      await vm.load();

      expect(vm.books.error, isNull);
      expect(vm.books.value, isEmpty);
    });

    test('a failed load is reported and can be retried', () async {
      repository.mineFailure = const BookFailure(BookFailureType.network);
      await vm.load();

      expect(vm.books.error, isNotNull);
      expect(vm.loadErrorMessage, contains('internet'));

      repository.mineFailure = null;
      repository.mine.addAll(fakeBooks('Mine', 1));
      await vm.load();
      expect(vm.books.error, isNull);
      expect(vm.books.value, hasLength(1));
    });

    test('greets by name once the profile has one, else by email', () async {
      expect(vm.displayName, 'reader@example.com');
      expect(vm.initials, 'R');

      profile.name = 'Ayan Rahman';
      await vm.load();

      expect(vm.displayName, 'Ayan Rahman');
      expect(vm.initials, 'AR');
    });

    test('the greeting follows the time of day', () {
      String at(int hour) => vm.greetingAt(DateTime(2026, 1, 1, hour));

      expect(at(5), 'Good morning');
      expect(at(11), 'Good morning');
      expect(at(12), 'Good noon');
      expect(at(14), 'Good noon');
      expect(at(15), 'Good afternoon');
      expect(at(17), 'Good afternoon');
      expect(at(18), 'Good evening');
      expect(at(19), 'Good evening');
      expect(at(20), 'Good night');
      expect(at(23), 'Good night');
      expect(at(0), 'Good night');
      expect(at(4), 'Good night');
    });

    test('shows the profile image once the profile has one', () async {
      expect(vm.avatar.value, isNull);

      profile.avatarUrl = 'https://example.com/avatar.jpg';
      await vm.load();

      expect(vm.avatar.value, isA<NetworkImage>());
    });

    test('books carry this reader\'s reading progress', () async {
      repository.mine.add(
        const BookEntity(
          id: 'b1',
          title: 'Microeconomics Lecture Notes',
          visibility: BookVisibility.private,
          pageCount: 70,
          currentPage: 30,
        ),
      );
      repository.mine.add(
        const BookEntity(
          id: 'b2',
          title: 'Export Documentation Guide',
          visibility: BookVisibility.private,
          pageCount: 45,
          currentPage: 45,
          isFinished: true,
        ),
      );
      repository.mine.add(
        const BookEntity(
          id: 'b3',
          title: 'Never opened',
          visibility: BookVisibility.private,
        ),
      );

      await vm.load();

      final books = vm.books.value!;
      expect(books[0].hasProgress, isTrue);
      expect(books[0].shownPage, 30);
      expect(books[0].percent, 43);
      expect(books[1].isFinished, isTrue);
      expect(books[1].percent, 100);
      expect(books[2].hasProgress, isFalse);
    });

    test('a saved page past the end is shown as the last page', () async {
      repository.mine.add(
        const BookEntity(
          id: 'b1',
          title: 'Short book',
          visibility: BookVisibility.private,
          pageCount: 10,
          currentPage: 99,
        ),
      );

      await vm.load();

      expect(vm.books.value!.single.shownPage, 10);
      expect(vm.books.value!.single.percent, 100);
    });
  });
}

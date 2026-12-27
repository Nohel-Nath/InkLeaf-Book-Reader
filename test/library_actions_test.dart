import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_entity.dart';
import 'package:inkleaf/app/domain/entities/book_visibility.dart';
import 'package:inkleaf/app/domain/use_case/rename_book_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/library_view_model.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/rename_book_view_model.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_book_repository.dart';

const _micro = BookEntity(
  id: 'b1',
  title: 'Microeconomics Lecture Notes',
  visibility: BookVisibility.private,
);

const _flutter = BookEntity(
  id: 'b2',
  title: 'My Flutter Study Notes',
  visibility: BookVisibility.public,
);

void main() {
  late FakeBookRepository repository;

  setUp(() async {
    repository = FakeBookRepository()..library.addAll([_micro, _flutter]);
    await setUpDiWithFakeAuth(
      FakeAuthRepository()..session = true,
      books: repository,
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  group('RenameBookUseCase', () {
    test('saves the title with extra spaces removed', () async {
      final result = await RenameBookUseCase(repository)(
        id: 'b1',
        title: '  Micro   Notes ',
      );

      expect(result is Ok<void>, isTrue);
      expect(repository.renamed, [('b1', 'Micro Notes')]);
    });

    test('refuses an empty or too-long title without saving', () async {
      final useCase = RenameBookUseCase(repository);

      final empty = await useCase(id: 'b1', title: '   ');
      final tooLong = await useCase(id: 'b1', title: 'a' * 201);

      for (final result in [empty, tooLong]) {
        final failure = (result as Error<void>).error as BookFailure;
        expect(failure.type, BookFailureType.invalidTitle);
      }
      expect(repository.renamed, isEmpty);
    });
  });

  group('RenameBookViewModel', () {
    late RenameBookViewModel vm;

    setUp(() => vm = RenameBookViewModel(BookItem.fromEntity(_micro)));
    tearDown(() => vm.dispose());

    test('starts with the current title and Save disabled', () {
      expect(vm.title.text, 'Microeconomics Lecture Notes');
      expect(vm.hasChanges.value, isFalse);
    });

    test('Save is enabled by a change and disabled if it is undone', () {
      vm.title.text = 'Micro Notes';
      expect(vm.hasChanges.value, isTrue);

      vm.title.text = 'Microeconomics Lecture Notes';
      expect(vm.hasChanges.value, isFalse);
    });

    test('extra spaces alone are not a change', () {
      vm.title.text = '  Microeconomics   Lecture Notes ';
      expect(vm.hasChanges.value, isFalse);
    });

    test('saves the new title', () async {
      vm.title.text = 'Micro Notes';

      final saved = await vm.save();

      expect(saved, isTrue);
      expect(vm.isSaving.value, isFalse);
      expect(repository.renamed, [('b1', 'Micro Notes')]);
    });

    test('an empty title shows a message under the field', () async {
      vm.title.text = '';

      final saved = await vm.save();

      expect(saved, isFalse);
      expect(vm.titleError.value, isNotNull);
      expect(repository.renamed, isEmpty);
    });

    test('a server failure shows a message, gone once the text changes',
        () async {
      repository.manageFailure = const BookFailure(BookFailureType.network);
      vm.title.text = 'Micro Notes';

      final saved = await vm.save();

      expect(saved, isFalse);
      expect(vm.titleError.value, contains('internet'));

      vm.title.text = 'Micro Notes 2';
      expect(vm.titleError.value, isNull);
    });
  });

  group('LibraryViewModel.delete', () {
    late LibraryViewModel vm;

    setUp(() => vm = LibraryViewModel());
    tearDown(() => vm.dispose());

    test('deletes the book, and it is gone after a reload', () async {
      await vm.load();
      final book = vm.lastBooks!.firstWhere((b) => b.id == 'b1');

      final error = await vm.delete(book);
      await vm.load();

      expect(error, isNull);
      expect(repository.deleted, ['b1']);
      expect(vm.lastBooks!.map((b) => b.id), ['b2']);
    });

    test('a failed delete gives a message and keeps the book', () async {
      await vm.load();
      repository.manageFailure = const BookFailure(
        BookFailureType.fileNotDeleted,
      );
      final book = vm.lastBooks!.first;

      final error = await vm.delete(book);

      expect(error, contains('nothing was changed'));
      await vm.load();
      expect(vm.lastBooks, hasLength(2));
    });
  });
}

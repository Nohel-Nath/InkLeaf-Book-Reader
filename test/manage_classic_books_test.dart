import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/use_case/delete_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_classic_books_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_classic_book_use_case.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_classic_books_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_edit_classic_view_model.dart';

import 'helpers/fake_classic_book_repository.dart';

const _pather = ClassicBookEntity(
  id: 'b1',
  title: 'Pather Panchali',
  author: 'Bibhutibhushan Bandyopadhyay',
  firstPublished: 1929,
  freeReason: FreeReason.authorDied,
);

const _gitanjali = ClassicBookEntity(
  id: 'b2',
  title: 'Gitanjali',
  author: 'Rabindranath Tagore',
  firstPublished: 1910,
  freeReason: FreeReason.openLicence,
);

void main() {
  late FakeClassicBookRepository repository;

  setUp(() async {
    repository = FakeClassicBookRepository()
      ..books.addAll([_pather, _gitanjali]);
    await getIt.reset();
    getIt.registerSingleton<GetClassicBooksUseCase>(
      GetClassicBooksUseCase(repository),
    );
    getIt.registerSingleton<UpdateClassicBookUseCase>(
      UpdateClassicBookUseCase(repository),
    );
    getIt.registerSingleton<DeleteClassicBookUseCase>(
      DeleteClassicBookUseCase(repository),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  test('FreeReason is read back from its stored value', () {
    expect(FreeReason.fromValue('author_died'), FreeReason.authorDied);
    expect(FreeReason.fromValue('open_licence'), FreeReason.openLicence);
    expect(FreeReason.fromValue('permission'), FreeReason.permission);
    expect(FreeReason.fromValue(null), FreeReason.permission);
    expect(FreeReason.fromValue('nonsense'), FreeReason.permission);
  });

  group('UpdateClassicBookUseCase', () {
    test('saves cleaned-up details', () async {
      final result = await UpdateClassicBookUseCase(repository)(
        id: 'b1',
        title: '  Pather   Panchali (1929) ',
        author: ' B. Bandyopadhyay ',
        firstPublished: ' 1929',
        freeReason: FreeReason.permission,
      );

      expect(result is Ok<ClassicBookEntity>, isTrue);
      final update = repository.updates.single;
      expect(update.title, 'Pather Panchali (1929)');
      expect(update.author, 'B. Bandyopadhyay');
      expect(update.firstPublished, 1929);
      expect(update.freeReason, FreeReason.permission);
    });

    test('refuses bad input without reaching the repository', () async {
      final result = await UpdateClassicBookUseCase(repository)(
        id: 'b1',
        title: '   ',
        author: 'Someone',
        firstPublished: '1929',
        freeReason: FreeReason.authorDied,
      );

      final failure = (result as Error<ClassicBookEntity>).error;
      expect(
        (failure as ClassicBookFailure).type,
        ClassicBookFailureType.invalidTitle,
      );
      expect(repository.updates, isEmpty);
    });
  });

  group('AdminClassicBooksViewModel', () {
    late AdminClassicBooksViewModel vm;

    setUp(() => vm = AdminClassicBooksViewModel());
    tearDown(() => vm.dispose());

    test('loads the books', () async {
      await vm.load();

      expect(vm.books.value?.map((b) => b.title), [
        'Pather Panchali',
        'Gitanjali',
      ]);
      expect(vm.books.error, isNull);
    });

    test('a failed load is reported and can be retried', () async {
      repository.manageFailure = const ClassicBookFailure(
        ClassicBookFailureType.network,
      );
      await vm.load();

      expect(vm.books.error, isNotNull);
      expect(vm.loadErrorMessage, contains('internet'));

      repository.manageFailure = null;
      await vm.load();
      expect(vm.books.error, isNull);
      expect(vm.books.value, hasLength(2));
    });

    test('deleting removes the book', () async {
      final error = await vm.delete(_pather);
      await vm.load();

      expect(error, isNull);
      expect(repository.deleted, ['b1']);
      expect(vm.books.value?.map((b) => b.id), ['b2']);
    });

    test('deleting a book that is already gone gives a message', () async {
      repository.books.clear();
      final error = await vm.delete(_pather);

      expect(error, contains('could not be found'));
    });
  });

  group('AdminEditClassicViewModel', () {
    late AdminEditClassicViewModel vm;

    setUp(() => vm = AdminEditClassicViewModel(_pather));
    tearDown(() => vm.dispose());

    test('starts with the current details', () {
      expect(vm.title.text, 'Pather Panchali');
      expect(vm.author.text, 'Bibhutibhushan Bandyopadhyay');
      expect(vm.firstPublished.text, '1929');
      expect(vm.reason.value, FreeReason.authorDied);
    });

    test('Save is disabled until something changes', () {
      expect(vm.hasChanges.value, isFalse);

      vm.title.text = 'Pather Panchali (Song of the Road)';
      expect(vm.hasChanges.value, isTrue);

      vm.title.text = 'Pather Panchali';
      expect(vm.hasChanges.value, isFalse);

      vm.selectReason(FreeReason.openLicence);
      expect(vm.hasChanges.value, isTrue);
      vm.selectReason(FreeReason.authorDied);
      expect(vm.hasChanges.value, isFalse);

      vm.firstPublished.text = '1930';
      expect(vm.hasChanges.value, isTrue);
    });

    test('extra spaces alone are not a change', () {
      vm.title.text = '  Pather   Panchali ';
      expect(vm.hasChanges.value, isFalse);
    });

    test('saves the changes', () async {
      vm.title.text = 'Pather Panchali (Song of the Road)';
      vm.selectReason(FreeReason.openLicence);

      final saved = await vm.save();

      expect(saved, isTrue);
      expect(vm.isSaving.value, isFalse);
      expect(
          repository.books.first.title, 'Pather Panchali (Song of the Road)',);
      expect(repository.books.first.freeReason, FreeReason.openLicence);
    });

    test('shows a message under an empty field and does not save', () async {
      vm.author.text = '';
      vm.firstPublished.text = 'abc';

      final saved = await vm.save();

      expect(saved, isFalse);
      expect(vm.authorError.value, isNotNull);
      expect(vm.yearError.value, isNotNull);
      expect(vm.titleError.value, isNull);
      expect(repository.updates, isEmpty);
    });

    test('a server failure becomes a message', () async {
      repository.manageFailure = const ClassicBookFailure(
        ClassicBookFailureType.network,
      );

      final saved = await vm.save();

      expect(saved, isFalse);
      expect(vm.errorMessage, contains('internet'));
      expect(vm.isSaving.value, isFalse);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/services/file_picker_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/use_case/add_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_live_classic_count_use_case.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_add_classic_view_model.dart';
import 'package:inkleaf/app/utils/validators.dart';

import 'helpers/fake_classic_book_repository.dart';

const _pdf = PickedDocument(
  name: 'pather_panchali.pdf',
  path: '/tmp/pather_panchali.pdf',
  sizeBytes: 7 * 1024 * 1024,
);

ClassicBookFailureType _failureType(Result<ClassicBookEntity> result) {
  return ((result as Error<ClassicBookEntity>).error as ClassicBookFailure)
      .type;
}

void main() {
  late FakeClassicBookRepository repository;

  setUp(() {
    repository = FakeClassicBookRepository();
  });

  group('rules', () {
    test('year must be a number from 1 to the current year', () {
      expect(Validators.firstPublishedYear('1929'), isNull);
      expect(Validators.firstPublishedYear(''), isNotNull);
      expect(Validators.firstPublishedYear('0'), isNotNull);
      expect(Validators.firstPublishedYear('19a9'), isNotNull);
      expect(Validators.firstPublishedYear('12345'), isNotNull);
      expect(Validators.firstPublishedYear('2030', currentYear: 2026), isNotNull);
    });

    test('file must be a PDF between 1 byte and 50 MB', () {
      String? check(String name, int size) =>
          Validators.pdfFile(name: name, sizeBytes: size);
      expect(check('a.pdf', 1), isNull);
      expect(check('A.PDF', Validators.maxBookFileBytes), isNull);
      expect(check('a.docx', 10), isNotNull);
      expect(check('a.pdf', 0), isNotNull);
      expect(check('a.pdf', Validators.maxBookFileBytes + 1), isNotNull);
    });
  });

  group('AddClassicBookUseCase', () {
    late AddClassicBookUseCase useCase;

    setUp(() => useCase = AddClassicBookUseCase(repository));

    test('publishes a cleaned-up draft', () async {
      final result = await useCase(
        title: '  Pather   Panchali ',
        author: ' Bibhutibhushan  Bandyopadhyay',
        firstPublished: ' 1929 ',
        freeReason: FreeReason.authorDied,
        file: _pdf,
      );

      expect(result is Ok<ClassicBookEntity>, isTrue);
      final draft = repository.published.single;
      expect(draft.title, 'Pather Panchali');
      expect(draft.author, 'Bibhutibhushan Bandyopadhyay');
      expect(draft.firstPublished, 1929);
      expect(draft.freeReason, FreeReason.authorDied);
      expect(draft.filePath, _pdf.path);
      expect(draft.fileSizeBytes, _pdf.sizeBytes);
    });

    test('refuses bad input without reaching the repository', () async {
      Future<Result<ClassicBookEntity>> run({
        String title = 'Gitanjali',
        String author = 'Tagore',
        String year = '1910',
        PickedDocument file = _pdf,
      }) {
        return useCase(
          title: title,
          author: author,
          firstPublished: year,
          freeReason: FreeReason.openLicence,
          file: file,
        );
      }

      expect(
        _failureType(await run(title: '   ')),
        ClassicBookFailureType.invalidTitle,
      );
      expect(
        _failureType(await run(author: '')),
        ClassicBookFailureType.invalidAuthor,
      );
      expect(
        _failureType(await run(year: 'abc')),
        ClassicBookFailureType.invalidYear,
      );
      expect(
        _failureType(
          await run(
            file: const PickedDocument(name: 'x.docx', path: '/x', sizeBytes: 5),
          ),
        ),
        ClassicBookFailureType.invalidFile,
      );
      expect(repository.published, isEmpty);
    });

    test('passes a repository failure on', () async {
      repository.failure = const Result.error(
        ClassicBookFailure(ClassicBookFailureType.notAllowed),
      );
      final result = await useCase(
        title: 'Devdas',
        author: 'Sarat Chandra',
        firstPublished: '1917',
        freeReason: FreeReason.permission,
        file: _pdf,
      );
      expect(_failureType(result), ClassicBookFailureType.notAllowed);
    });
  });

  group('GetLiveClassicCountUseCase', () {
    test('reports how many classics are live', () async {
      repository.liveCount = 1;
      final result = await GetLiveClassicCountUseCase(repository)();
      expect((result as Ok<int>).value, 1);
    });
  });

  group('AdminAddClassicViewModel', () {
    late FakeFilePickerService picker;
    late AdminAddClassicViewModel vm;

    setUp(() async {
      await getIt.reset();
      picker = FakeFilePickerService()..result = _pdf;
      getIt.registerSingleton<FilePickerService>(picker);
      getIt.registerSingleton<AddClassicBookUseCase>(
        AddClassicBookUseCase(repository),
      );
      vm = AdminAddClassicViewModel();
    });

    tearDown(() async {
      vm.dispose();
      await getIt.reset();
    });

    test('shows a message under every empty field and does not publish',
        () async {
      final book = await vm.publish();

      expect(book, isNull);
      expect(vm.fileError.value, isNotNull);
      expect(vm.titleError.value, isNotNull);
      expect(vm.authorError.value, isNotNull);
      expect(vm.yearError.value, isNotNull);
      expect(repository.published, isEmpty);
    });

    test('publishes once a file and the details are in', () async {
      await vm.chooseFile();
      expect(vm.file.value, _pdf);
      vm.title.text = 'Pather Panchali';
      vm.author.text = 'Bibhutibhushan Bandyopadhyay';
      vm.firstPublished.text = '1929';
      vm.selectReason(FreeReason.openLicence);

      final book = await vm.publish();

      expect(book?.title, 'Pather Panchali');
      expect(repository.published.single.freeReason, FreeReason.openLicence);
      expect(vm.isPublishing.value, isFalse);
      expect(vm.errorMessage, isNull);
    });

    test('a file over 50 MB is not kept and says why', () async {
      picker.result = const PickedDocument(
        name: 'huge.pdf',
        path: '/huge.pdf',
        sizeBytes: Validators.maxBookFileBytes + 1,
      );
      await vm.chooseFile();

      expect(vm.file.value, isNull);
      expect(vm.fileError.value, contains('50 MB'));
    });

    test('backing out of the picker keeps the earlier choice', () async {
      await vm.chooseFile();
      picker.result = null;
      await vm.chooseFile();

      expect(vm.file.value, _pdf);
    });

    test('a server failure becomes a message and stops the spinner', () async {
      await vm.chooseFile();
      vm.title.text = 'Devdas';
      vm.author.text = 'Sarat Chandra';
      vm.firstPublished.text = '1917';
      repository.failure = const Result.error(
        ClassicBookFailure(ClassicBookFailureType.network),
      );

      final book = await vm.publish();

      expect(book, isNull);
      expect(vm.errorMessage, contains('internet'));
      expect(vm.isPublishing.value, isFalse);
    });
  });
}

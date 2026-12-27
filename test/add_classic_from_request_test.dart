import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/use_case/add_classic_book_use_case.dart';

import 'helpers/fake_classic_book_repository.dart';

void main() {
  late FakeClassicBookRepository repository;
  late AddClassicBookUseCase useCase;

  setUp(() {
    repository = FakeClassicBookRepository();
    useCase = AddClassicBookUseCase(repository);
  });

  test('a request is added as a classic by copying its file', () async {
    final result = await useCase(
      title: ' The Communist  Manifesto ',
      author: 'Karl Marx',
      firstPublished: '1848',
      freeReason: FreeReason.authorDied,
      copyFromBookId: 'request-1',
      edition: 'Samuel Moore translation',
      publisher: '  ',
      publicationYear: '1888',
    );

    expect(result, isA<Ok<Object?>>());
    final draft = repository.published.single;
    expect(draft.title, 'The Communist Manifesto');
    expect(draft.copyFromBookId, 'request-1');
    expect(draft.filePath, isEmpty);
    expect(draft.edition, 'Samuel Moore translation');
    expect(draft.publisher, isNull);
    expect(draft.publicationYear, 1888);
  });

  test('a file chosen on the device wins over the submitted one', () async {
    await useCase(
      title: 'T',
      author: 'A',
      firstPublished: '1848',
      freeReason: FreeReason.authorDied,
      copyFromBookId: 'request-1',
      file: const PickedDocument(
        name: 'clean.pdf',
        path: '/tmp/clean.pdf',
        sizeBytes: 1000,
      ),
    );

    final draft = repository.published.single;
    expect(draft.copyFromBookId, isNull);
    expect(draft.filePath, '/tmp/clean.pdf');
  });

  test('with no file and no request, a file is required', () async {
    final result = await useCase(
      title: 'T',
      author: 'A',
      firstPublished: '1848',
      freeReason: FreeReason.authorDied,
    );

    expect(result, isA<Error<Object?>>());
    final error = (result as Error<Object?>).error;
    expect(
      error is ClassicBookFailure &&
          error.type == ClassicBookFailureType.invalidFile,
      isTrue,
    );
    expect(repository.published, isEmpty);
  });

  test('the first-published year is still required for a request', () async {
    final result = await useCase(
      title: 'T',
      author: 'A',
      firstPublished: '',
      freeReason: FreeReason.authorDied,
      copyFromBookId: 'request-1',
    );
    expect(result, isA<Error<Object?>>());
  });
}

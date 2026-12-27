import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/domain/use_case/submit_book_for_review_use_case.dart';

import 'helpers/fake_book_repository.dart';

void main() {
  late FakeBookRepository repository;
  late SubmitBookForReviewUseCase useCase;

  setUp(() {
    repository = FakeBookRepository();
    useCase = SubmitBookForReviewUseCase(repository);
  });

  test('own notes are sent as before, with no book details', () async {
    final result = await useCase(
      id: 'b1',
      kind: SharedWorkKind.notes,
      description: ' My summary ',
    );

    expect(result, isA<Ok<void>>());
    expect(repository.submissions, [('b1', 'notes', 'My summary')]);
    expect(repository.publishedDetails, isEmpty);
  });

  test('"Other" sends the cleaned-up book details as a book', () async {
    final result = await useCase(
      id: 'b1',
      kind: SharedWorkKind.other,
      title: '  The Communist   Manifesto ',
      author: 'Karl Marx',
      edition: ' Samuel Moore translation ',
      publisher: '   ',
      publicationYear: '1888',
    );

    expect(result, isA<Ok<void>>());
    expect(repository.submissions.single.$2, 'book');
    final details = repository.publishedDetails.single;
    expect(details.title, 'The Communist Manifesto');
    expect(details.author, 'Karl Marx');
    expect(details.edition, 'Samuel Moore translation');
    expect(details.publisher, isNull);
    expect(details.publicationYear, 1888);
  });

  test('"Other" needs a title, an author and an edition', () async {
    for (final fields in [
      (title: '', author: 'A', edition: 'E'),
      (title: 'T', author: '', edition: 'E'),
      (title: 'T', author: 'A', edition: ' '),
    ]) {
      final result = await useCase(
        id: 'b1',
        kind: SharedWorkKind.other,
        title: fields.title,
        author: fields.author,
        edition: fields.edition,
      );
      expect(result, isA<Error<void>>());
      final error = (result as Error<void>).error;
      expect(
        error is BookFailure && error.type == BookFailureType.invalidDetails,
        isTrue,
      );
    }
    expect(repository.submissions, isEmpty);
  });

  test('"Other" refuses a year that is not a year', () async {
    final result = await useCase(
      id: 'b1',
      kind: SharedWorkKind.other,
      title: 'T',
      author: 'A',
      edition: 'E',
      publicationYear: 'abcd',
    );
    expect(result, isA<Error<void>>());
  });
}

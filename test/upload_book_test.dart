import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/domain/entities/upload_cancellation.dart';
import 'package:inkleaf/app/domain/use_case/upload_book_use_case.dart';

import 'helpers/fake_book_upload_repository.dart';

const _draft = BookUploadDraft(
  title: '  Microeconomics   Lecture Notes ',
  fileName: 'micro_lecture_final_v3.pdf',
  filePath: '/tmp/micro_lecture_final_v3.pdf',
  fileSizeBytes: 4 * 1024 * 1024,
);

BookFailureType _failureType(BookUploadProgress progress) {
  return (progress.failure! as BookFailure).type;
}

void main() {
  late FakeBookUploadRepository repository;

  setUp(() {
    repository = FakeBookUploadRepository();
  });

  group('UploadBookUseCase', () {
    late UploadBookUseCase useCase;

    setUp(() => useCase = UploadBookUseCase(repository));

    test('goes through every step and ends ready', () async {
      final events = await useCase(_draft).toList();

      expect(events.map((e) => e.stage), [
        BookUploadStage.creating,
        BookUploadStage.uploading,
        BookUploadStage.uploaded,
        BookUploadStage.finishing,
        BookUploadStage.ready,
      ]);
      expect(events.last.bookId, 'book-1');
      expect(repository.uploaded, ['book-1']);
      expect(repository.completed, ['book-1']);
      expect(repository.discarded, isEmpty);
    });

    test('saves the title with extra spaces removed', () async {
      await useCase(_draft).toList();

      expect(repository.created.single.title, 'Microeconomics Lecture Notes');
    });

    test('refuses an empty title without creating anything', () async {
      final events = await useCase(_draft.copyWith(title: '   ')).toList();

      expect(events.single.stage, BookUploadStage.failed);
      expect(_failureType(events.single), BookFailureType.invalidTitle);
      expect(repository.created, isEmpty);
    });

    test('refuses a file that is not a PDF or is over 50 MB', () async {
      const word = BookUploadDraft(
        title: 'Notes',
        fileName: 'notes.docx',
        filePath: '/tmp/notes.docx',
        fileSizeBytes: 1000,
      );
      const huge = BookUploadDraft(
        title: 'Notes',
        fileName: 'notes.pdf',
        filePath: '/tmp/notes.pdf',
        fileSizeBytes: 50 * 1024 * 1024 + 1,
      );

      for (final draft in [word, huge]) {
        final events = await useCase(draft).toList();
        expect(_failureType(events.single), BookFailureType.invalidFile);
      }
      expect(repository.created, isEmpty);
    });

    test('a failure creating the record stops there', () async {
      repository.createFailure = const BookFailure(BookFailureType.network);

      final events = await useCase(_draft).toList();

      expect(events.last.stage, BookUploadStage.failed);
      expect(events.last.failedDuring, BookUploadStage.creating);
      expect(repository.uploaded, isEmpty);
      expect(repository.discarded, isEmpty);
    });

    test('a failed file upload removes the record again', () async {
      repository.uploadFailure = const BookFailure(BookFailureType.network);

      final events = await useCase(_draft).toList();

      expect(events.last.stage, BookUploadStage.failed);
      expect(events.last.failedDuring, BookUploadStage.uploading);
      expect(repository.discarded, ['book-1']);
      expect(repository.completed, isEmpty);
    });

    test('a failure finishing removes the record and file', () async {
      repository.completeFailure = const BookFailure(BookFailureType.unknown);

      final events = await useCase(_draft).toList();

      expect(events.last.stage, BookUploadStage.failed);
      expect(events.last.failedDuring, BookUploadStage.finishing);
      expect(repository.discarded, ['book-1']);
    });

    test('cancelling while the file is sent cleans up and stops', () async {
      final cancellation = UploadCancellation();
      final gate = Completer<void>();
      repository.uploadGate = gate.future;

      final events = <BookUploadProgress>[];
      final done = useCase(_draft, cancellation: cancellation).forEach(
        events.add,
      );
      await pumpEventQueue();

      cancellation.cancel();
      gate.complete();
      await done;

      expect(events.last.stage, BookUploadStage.cancelled);
      expect(repository.discarded, ['book-1']);
      expect(repository.completed, isEmpty);
    });
  });

  group('BookUploadService', () {
    late BookUploadService service;

    setUp(() async {
      await getIt.reset();
      getIt.registerSingleton<UploadBookUseCase>(UploadBookUseCase(repository));
      service = BookUploadService();
    });

    tearDown(() async {
      await getIt.reset();
    });

    test('runs an upload to the end', () async {
      expect(service.start(_draft), isTrue);
      await pumpEventQueue();

      expect(service.session.value?.progress.stage, BookUploadStage.ready);
      expect(service.isBusy, isFalse);
    });

    test('refuses a second upload while one is going', () async {
      final gate = Completer<void>();
      repository.uploadGate = gate.future;

      expect(service.start(_draft), isTrue);
      await pumpEventQueue();
      expect(service.isBusy, isTrue);
      expect(service.start(_draft), isFalse);

      gate.complete();
      await pumpEventQueue();
      expect(service.isBusy, isFalse);
    });

    test('cancel stops it at once and cleans up afterwards', () async {
      final gate = Completer<void>();
      repository.uploadGate = gate.future;

      service.start(_draft);
      await pumpEventQueue();
      service.cancel();

      expect(service.session.value?.progress.stage, BookUploadStage.cancelled);
      expect(service.isBusy, isFalse);

      gate.complete();
      await pumpEventQueue();

      // The cancelled upload's later reports do not bring it back to life.
      expect(service.session.value?.progress.stage, BookUploadStage.cancelled);
      expect(repository.discarded, ['book-1']);
    });

    test('retry starts a failed upload again', () async {
      repository.uploadFailure = const BookFailure(BookFailureType.network);
      service.start(_draft);
      await pumpEventQueue();
      expect(service.session.value?.progress.stage, BookUploadStage.failed);

      repository.uploadFailure = null;
      service.retry();
      await pumpEventQueue();

      expect(service.session.value?.progress.stage, BookUploadStage.ready);
    });
  });
}

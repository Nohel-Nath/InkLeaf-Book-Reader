import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/core/exceptions/book_failure.dart';
import 'package:inkleaf/app/core/model/upload_session.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_draft.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/presentation/modules/upload/view_model/uploading_view_model.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/guest_reader_view_model.dart';
import 'package:inkleaf/app/routes/open_with_handler.dart';

void main() {
  const document = PickedDocument(
    name: 'micro_lecture__final_v3.PDF',
    path: '/cache/incoming/1/micro_lecture__final_v3.PDF',
    sizeBytes: 4200000,
  );

  late GuestReaderViewModel vm;

  setUp(() => vm = GuestReaderViewModel(document));
  tearDown(() => vm.dispose());

  group('GuestReaderViewModel', () {
    test('title drops .pdf and reads underscores as spaces', () {
      expect(vm.title, 'micro lecture final v3');
    });

    test('page changes are ignored until the page count is known', () {
      vm.nextPage();
      vm.goToPage(5);
      expect(vm.pageRequest.value, isNull);
    });

    test('next, previous and go to page stay within the PDF', () {
      vm.onDocumentReady(10);
      vm.onPageChanged(1);

      vm.previousPage();
      expect(vm.pageRequest.value, isNull, reason: 'already on page 1');

      vm.nextPage();
      expect(vm.pageRequest.value?.page, 2);
      expect(vm.pageRequest.value?.animated, isTrue);

      vm.goToPage(99);
      expect(vm.pageRequest.value?.page, 10);
      expect(vm.pageRequest.value?.animated, isFalse);
    });

    test('dragging the seekbar previews a page, letting go clears it', () {
      vm.onDocumentReady(10);
      vm.previewPageChanged(7);
      expect(vm.previewPage.value, 7);
      vm.goToPage(7);
      expect(vm.previewPage.value, isNull);
    });

    test('the zoom button steps 100, 120 ... 200 and back to 100', () {
      expect(vm.zoom.value, 100);
      vm.cycleZoom();
      expect(vm.zoom.value, 120);
      vm.setZoom(200);
      vm.cycleZoom();
      expect(vm.zoom.value, 100);
    });

    test('a PDF that cannot be opened is reported', () {
      vm.onDocumentFailed();
      expect(vm.failed.value, isTrue);
    });
  });

  group('OpenWithHandler.guestFileProblem', () {
    test('accepts a PDF of any size, with no upload limit', () {
      expect(
        OpenWithHandler.guestFileProblem(name: 'big.pdf', sizeBytes: 90000000),
        isNull,
      );
    });

    test('refuses a file that is not a PDF or is empty', () {
      expect(
        OpenWithHandler.guestFileProblem(name: 'a.docx', sizeBytes: 10),
        isNotNull,
      );
      expect(
        OpenWithHandler.guestFileProblem(name: 'a.pdf', sizeBytes: 0),
        isNotNull,
      );
    });
  });

  group('UploadingViewModel.isOffline', () {
    const draft = BookUploadDraft(
      title: 'Notes',
      fileName: 'notes.pdf',
      filePath: '/cache/incoming/1/notes.pdf',
      fileSizeBytes: 1000,
    );

    late UploadingViewModel uploading;

    setUp(() {
      getIt.registerSingleton<BookUploadService>(BookUploadService());
      uploading = UploadingViewModel();
    });
    tearDown(() async {
      uploading.dispose();
      await getIt.reset();
    });

    UploadSession failedWith(BookFailureType type) => UploadSession(
          draft,
          BookUploadProgress.failed(
            BookFailure(type),
            during: BookUploadStage.creating,
          ),
        );

    test('a connection failure means offline', () {
      expect(uploading.isOffline(failedWith(BookFailureType.network)), isTrue);
    });

    test('other failures are not treated as offline', () {
      expect(uploading.isOffline(failedWith(BookFailureType.notAllowed)), isFalse);
      expect(uploading.isOffline(failedWith(BookFailureType.serverError)), isFalse);
    });

    test('an upload that is still going or ready is not offline', () {
      const running = UploadSession(
        draft,
        BookUploadProgress(BookUploadStage.uploading),
      );
      expect(uploading.isOffline(running), isFalse);
    });
  });
}

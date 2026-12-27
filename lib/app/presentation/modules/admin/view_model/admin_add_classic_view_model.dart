import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/services/book_cover_service.dart';
import 'package:inkleaf/app/core/services/file_picker_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/domain/use_case/add_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/decide_review_request_use_case.dart';
import 'package:inkleaf/app/utils/classic_book_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

class AdminAddClassicViewModel extends ViewModel {
  /// A reader's request to share a published book, when the admin came from
  /// the review queue ("Approve as a classic"). Its details fill the form,
  /// and its PDF is copied into the new classic, so it is not uploaded again.
  /// The reader's own book is not changed beyond going back to private.
  final ReviewRequestEntity? request;

  AdminAddClassicViewModel({this.request})
      : title = TextEditingController(text: request?.title),
        author = TextEditingController(text: request?.author),
        edition = TextEditingController(text: request?.edition),
        publisher = TextEditingController(text: request?.publisher),
        publicationYear = TextEditingController(
          text: request?.publicationYear?.toString(),
        );

  final AddClassicBookUseCase _addClassicBook = getIt<AddClassicBookUseCase>();
  final DecideReviewRequestUseCase _decideRequest =
      getIt<DecideReviewRequestUseCase>();
  final FilePickerService _filePicker = getIt<FilePickerService>();

  final TextEditingController title;
  final TextEditingController author;

  /// Which edition or translation this is (optional).
  final TextEditingController edition;

  /// Who published this edition and in which year (both optional).
  final TextEditingController publisher;
  final TextEditingController publicationYear;

  /// The year the work was first published. The admin always enters this
  /// themselves: a reader's request only knows the year of its edition.
  final TextEditingController firstPublished = TextEditingController();

  late final MutableState<PickedDocument?> file =
      createMutableState<PickedDocument?>(initialValue: null);

  late final MutableState<FreeReason> reason =
      createMutableState<FreeReason>(initialValue: FreeReason.authorDied);

  late final MutableState<String?> fileError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> titleError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> authorError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> yearError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> editionError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> publisherError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> publicationYearError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isPublishing =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under a field (for example
  /// no internet). The screen shows it in a snackbar.
  String? errorMessage;

  /// Set when the book was published but the reader's request could not be
  /// closed afterwards. The screen tells the admin.
  String? followUpWarning;

  /// Whether the PDF comes from the reader's submitted book: there is a
  /// request and the admin has not chosen a different file.
  bool get usesSubmittedFile => request != null && file.value == null;

  /// The size of the reader's submitted PDF, when known.
  int? get submittedFileSizeBytes => request?.fileSizeBytes;

  void selectReason(FreeReason value) => reason.value = value;

  /// Opens the file picker. A file that cannot be used (for example one over
  /// 50 MB) is not kept; the reason shows under the file box instead.
  Future<void> chooseFile() async {
    final PickedDocument? picked;
    try {
      picked = await _filePicker.pickPdf();
    } on Exception {
      fileError.value = 'That file could not be opened. Please try another.';
      return;
    }
    if (picked == null) return;

    final problem = Validators.pdfFile(
      name: picked.name,
      sizeBytes: picked.sizeBytes,
    );
    file.value = problem == null ? picked : null;
    fileError.value = problem;
  }

  /// Shows a message under every field that is not valid. Returns true when
  /// everything is fine.
  bool validate() {
    final picked = file.value;
    // With a request the PDF is already there, so a file is not required.
    fileError.value =
        picked == null && request == null ? 'Choose the book PDF first' : null;
    titleError.value = Validators.bookTitle(title.text.trim());
    authorError.value = Validators.author(author.text.trim());
    yearError.value = Validators.firstPublishedYear(firstPublished.text.trim());
    editionError.value = null;
    publisherError.value = null;
    final publicationText = publicationYear.text.trim();
    publicationYearError.value = publicationText.isEmpty
        ? null
        : Validators.firstPublishedYear(publicationText);
    return fileError.value == null &&
        titleError.value == null &&
        authorError.value == null &&
        yearError.value == null &&
        publicationYearError.value == null;
  }

  /// Publishes the book (uploading the chosen PDF, or copying the reader's
  /// submitted one). Returns the new book, or null when it failed (the reason
  /// is under a field or in [errorMessage]).
  Future<ClassicBookEntity?> publish() async {
    errorMessage = null;
    followUpWarning = null;
    if (!validate()) return null;

    isPublishing.value = true;
    try {
      final result = await _addClassicBook(
        title: title.text,
        author: author.text,
        firstPublished: firstPublished.text,
        freeReason: reason.value,
        edition: edition.text,
        publisher: publisher.text,
        publicationYear: publicationYear.text,
        file: file.value,
        copyFromBookId: request?.bookId,
      );
      switch (result) {
        case Ok(:final value):
          // A classic copied from a reader's book gets that book's cover on
          // the server; one made from a chosen PDF gets page 1 of it.
          final chosen = file.value;
          if (request == null && chosen != null) {
            await getIt<BookCoverService>().publish(value.id, chosen.path);
          }
          await _closeRequest(value.id);
          return value;
        case Error(:final error):
          _showFailure(error);
          return null;
      }
    } finally {
      isPublishing.value = false;
    }
  }

  /// Closes the reader's request now that the classic is live: their own
  /// book goes back to private. The classic is already published, so a
  /// failure here must not hide that. It is tried twice, and if it still
  /// fails the admin is told to close the request.
  Future<void> _closeRequest(String classicBookId) async {
    final current = request;
    if (current == null) return;
    for (var attempt = 0; attempt < 2; attempt++) {
      final result = await _decideRequest.closeAsClassic(
        current.bookId,
        classicBookId: classicBookId,
      );
      if (result is Ok) return;
      if (result case Error(:final error)) {
        debugPrint('[Review] could not close ${current.bookId}: $error');
      }
    }
    followUpWarning = 'The classic was added, but the reader\'s request is '
        'still in the queue. Do not add it again.';
  }

  void _showFailure(Object error) {
    final message = classicBookErrorMessage(error);
    if (error is ClassicBookFailure) {
      switch (error.type) {
        case ClassicBookFailureType.invalidTitle:
          titleError.value = message;
          return;
        case ClassicBookFailureType.invalidAuthor:
          authorError.value = message;
          return;
        case ClassicBookFailureType.invalidYear:
          yearError.value = message;
          return;
        case ClassicBookFailureType.invalidEdition:
          editionError.value = message;
          return;
        case ClassicBookFailureType.invalidPublisher:
          publisherError.value = message;
          return;
        case ClassicBookFailureType.invalidPublicationYear:
          publicationYearError.value = message;
          return;
        case ClassicBookFailureType.invalidFile:
        case ClassicBookFailureType.fileTooLarge:
          fileError.value = message;
          return;
        default:
          break;
      }
    }
    errorMessage = message;
  }

  @override
  void dispose() {
    title.dispose();
    author.dispose();
    edition.dispose();
    publisher.dispose();
    publicationYear.dispose();
    firstPublished.dispose();
    super.dispose();
  }
}

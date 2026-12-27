import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/submit_book_for_review_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class ShareBookViewModel extends ViewModel {
  final BookItem book;

  ShareBookViewModel(this.book)
      : title = TextEditingController(text: book.title);

  final SubmitBookForReviewUseCase _submit =
      getIt<SubmitBookForReviewUseCase>();

  /// Whether the reader is sharing "My own notes", "My own writing", or
  /// "Other" (a published book).
  late final MutableState<SharedWorkKind> kind =
      createMutableState<SharedWorkKind>(initialValue: SharedWorkKind.notes);

  /// The short description for readers (optional).
  final TextEditingController description = TextEditingController();

  // The fields for "Other". They start from the book's own title, since that
  // is usually what the file is called.
  final TextEditingController title;
  final TextEditingController author = TextEditingController();
  final TextEditingController edition = TextEditingController();
  final TextEditingController publisher = TextEditingController();
  final TextEditingController publicationYear = TextEditingController();

  late final MutableState<String?> titleError =
      createMutableState<String?>(initialValue: null);
  late final MutableState<String?> authorError =
      createMutableState<String?>(initialValue: null);
  late final MutableState<String?> editionError =
      createMutableState<String?>(initialValue: null);
  late final MutableState<String?> publisherError =
      createMutableState<String?>(initialValue: null);
  late final MutableState<String?> yearError =
      createMutableState<String?>(initialValue: null);

  /// The confirmation box. Send for review stays disabled until it is
  /// ticked. What it confirms depends on [kind].
  late final MutableState<bool> agreed =
      createMutableState<bool>(initialValue: false);

  late final MutableState<bool> isSending =
      createMutableState<bool>(initialValue: false);

  /// Why sending failed, shown in the sheet.
  late final MutableState<String?> error =
      createMutableState<String?>(initialValue: null);

  bool get isOther => kind.value == SharedWorkKind.other;

  void selectKind(SharedWorkKind value) {
    if (kind.value == value) return;
    // Own notes and own writing are confirmed the same way. "Other" confirms
    // something different, so moving to or from it asks again.
    final changesConfirmation =
        (value == SharedWorkKind.other) != (kind.value == SharedWorkKind.other);
    kind.value = value;
    if (changesConfirmation) agreed.value = false;
    error.value = null;
  }

  void toggleAgreed() => agreed.value = !agreed.value;

  /// Shows a message under every field of a published book that is not
  /// valid. Returns true when they are all fine.
  bool _validateOther() {
    String tidy(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');
    titleError.value =
        SubmitBookForReviewUseCase.titleProblem(tidy(title.text));
    authorError.value =
        SubmitBookForReviewUseCase.authorProblem(tidy(author.text));
    editionError.value =
        SubmitBookForReviewUseCase.editionProblem(tidy(edition.text));
    publisherError.value =
        SubmitBookForReviewUseCase.publisherProblem(tidy(publisher.text));
    yearError.value =
        SubmitBookForReviewUseCase.yearProblem(publicationYear.text.trim());
    return titleError.value == null &&
        authorError.value == null &&
        editionError.value == null &&
        publisherError.value == null &&
        yearError.value == null;
  }

  /// Sends the book for review. Returns true on success; otherwise a message
  /// under a field or in [error] says why.
  Future<bool> send() async {
    if (isSending.value || !agreed.value) return false;
    error.value = null;
    if (isOther && !_validateOther()) return false;

    isSending.value = true;
    try {
      final result = await _submit(
        id: book.id,
        kind: kind.value,
        description: description.text,
        title: title.text,
        author: author.text,
        edition: edition.text,
        publisher: publisher.text,
        publicationYear: publicationYear.text,
      );
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          this.error.value = bookErrorMessage(error);
          return false;
      }
    } finally {
      isSending.value = false;
    }
  }

  @override
  void dispose() {
    description.dispose();
    title.dispose();
    author.dispose();
    edition.dispose();
    publisher.dispose();
    publicationYear.dispose();
    super.dispose();
  }
}

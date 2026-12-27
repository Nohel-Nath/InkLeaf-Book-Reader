import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/classic_book_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/use_case/update_classic_book_use_case.dart';
import 'package:inkleaf/app/utils/classic_book_failure_message.dart';
import 'package:inkleaf/app/utils/validators.dart';

class AdminEditClassicViewModel extends ViewModel {
  final ClassicBookEntity book;

  AdminEditClassicViewModel(this.book);

  final UpdateClassicBookUseCase _updateClassicBook =
      getIt<UpdateClassicBookUseCase>();

  late final TextEditingController title = TextEditingController(
    text: book.title,
  );
  late final TextEditingController author = TextEditingController(
    text: book.author,
  );
  late final TextEditingController firstPublished = TextEditingController(
    text: '${book.firstPublished}',
  );

  late final MutableState<FreeReason> reason =
      createMutableState<FreeReason>(initialValue: book.freeReason);

  late final MutableState<String?> titleError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> authorError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<String?> yearError =
      createMutableState<String?>(initialValue: null);

  /// Whether anything differs from the saved book. Save stays disabled
  /// until it does, and goes back to disabled if the change is undone.
  late final MutableState<bool> hasChanges = _createHasChanges();

  late final MutableState<bool> isSaving =
      createMutableState<bool>(initialValue: false);

  /// Message for a failure that does not belong under a field (for example
  /// no internet). The screen shows it in a snackbar.
  String? errorMessage;

  void selectReason(FreeReason value) {
    reason.value = value;
    _refreshHasChanges();
  }

  MutableState<bool> _createHasChanges() {
    final state = createMutableState<bool>(initialValue: false);
    for (final controller in [title, author, firstPublished]) {
      controller.addListener(_refreshHasChanges);
    }
    return state;
  }

  void _refreshHasChanges() {
    hasChanges.value = _tidy(title.text) != book.title ||
        _tidy(author.text) != book.author ||
        firstPublished.text.trim() != '${book.firstPublished}' ||
        reason.value != book.freeReason;
  }

  /// Extra spaces do not count as a change, because they are not saved.
  static String _tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Shows a message under every field that is not valid. Returns true when
  /// everything is fine.
  bool validate() {
    titleError.value = Validators.bookTitle(title.text.trim());
    authorError.value = Validators.author(author.text.trim());
    yearError.value = Validators.firstPublishedYear(firstPublished.text.trim());
    return titleError.value == null &&
        authorError.value == null &&
        yearError.value == null;
  }

  /// Saves the changes. Returns true on success; otherwise the reason is
  /// under a field or in [errorMessage].
  Future<bool> save() async {
    errorMessage = null;
    if (!validate()) return false;

    isSaving.value = true;
    try {
      final result = await _updateClassicBook(
        id: book.id,
        title: title.text,
        author: author.text,
        firstPublished: firstPublished.text,
        freeReason: reason.value,
      );
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          _showFailure(error);
          return false;
      }
    } finally {
      isSaving.value = false;
    }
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
    firstPublished.dispose();
    super.dispose();
  }
}

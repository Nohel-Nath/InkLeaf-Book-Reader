import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/rename_book_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class RenameBookViewModel extends ViewModel {
  final BookItem book;

  RenameBookViewModel(this.book);

  final RenameBookUseCase _renameBook = getIt<RenameBookUseCase>();

  late final TextEditingController title = TextEditingController(
    text: book.title,
  );

  /// Why the title could not be saved, shown under the field. It goes away as
  /// soon as the reader changes the text.
  late final MutableState<String?> titleError =
      createMutableState<String?>(initialValue: null);

  late final MutableState<bool> isSaving =
      createMutableState<bool>(initialValue: false);

  /// Whether the title differs from the current one. Save stays disabled
  /// until it does, and goes back to disabled if the change is undone.
  late final MutableState<bool> hasChanges = _createHasChanges();

  MutableState<bool> _createHasChanges() {
    final state = createMutableState<bool>(initialValue: false);
    title.addListener(_onTitleChanged);
    return state;
  }

  void _onTitleChanged() {
    hasChanges.value = _tidy(title.text) != book.title;
    if (titleError.value != null) titleError.value = null;
  }

  /// Extra spaces do not count as a change, because they are not saved.
  static String _tidy(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Saves the new title. Returns true on success; otherwise the reason is
  /// under the field.
  Future<bool> save() async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      final result = await _renameBook(id: book.id, title: title.text);
      switch (result) {
        case Ok():
          return true;
        case Error(:final error):
          titleError.value = bookErrorMessage(error);
          return false;
      }
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }
}

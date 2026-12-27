import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';

class GoToPageViewModel extends ViewModel {
  final int initialPage;
  final int pageCount;

  GoToPageViewModel({required this.initialPage, required this.pageCount});

  late final TextEditingController controller =
      TextEditingController(text: '$initialPage');

  /// The page chosen so far, kept in step with both the number box and the
  /// slider.
  late final MutableState<int> page =
      createMutableState<int>(initialValue: initialPage);

  /// Typing a number moves the slider. A number past the last page becomes
  /// the last page; an empty box keeps the page it had.
  void onTextChanged(String text) {
    final typed = int.tryParse(text);
    if (typed == null) return;
    final clamped = typed.clamp(1, pageCount).toInt();
    if (clamped != typed) _setText(clamped);
    page.value = clamped;
  }

  /// Dragging the slider updates the number box.
  void onSliderChanged(double value) {
    final chosen = value.round();
    page.value = chosen;
    _setText(chosen);
  }

  void _setText(int value) {
    final text = '$value';
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

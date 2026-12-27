import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';

class RejectRequestViewModel extends ViewModel {
  static const List<String> reasons = [
    'It copies a published book',
    "It isn't the reader's own work",
    'Wrong or broken file',
    'Something else',
  ];

  /// Index of the chosen reason in [reasons].
  late final MutableState<int> selectedReason =
      createMutableState<int>(initialValue: 0);

  /// Whether the message box has focus, which outlines it in mint.
  late final MutableState<bool> isMessageFocused =
      createMutableState<bool>(initialValue: false);

  late final FocusNode messageFocus = FocusNode()
    ..addListener(() => isMessageFocused.value = messageFocus.hasFocus);

  /// The optional message to the reader.
  final TextEditingController message = TextEditingController();

  void selectReason(int index) => selectedReason.value = index;

  @override
  void dispose() {
    message.dispose();
    messageFocus.dispose();
    super.dispose();
  }
}

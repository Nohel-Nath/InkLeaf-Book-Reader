import 'package:flutter/services.dart';

/// How a person's name is cleaned up before it is shown or saved.
abstract class NameFormatter {
  NameFormatter._();

  static const int maxLength = 80;

  /// Removes spaces at both ends and capitalises the first letter. Everything
  /// else is kept exactly as the user typed it.
  static String normalize(String input) => capitalizeFirst(input.trim());

  /// Makes the first character a capital letter and leaves the rest alone.
  /// Scripts without capitals (such as Bangla) are returned unchanged.
  static String capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    final first = String.fromCharCode(text.runes.first);
    return first.toUpperCase() + text.substring(first.length);
  }
}

/// Capitalises the first letter as the user types, so what they see is what
/// will be saved.
class CapitalizeFirstLetterFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final capitalized = NameFormatter.capitalizeFirst(newValue.text);
    if (capitalized == newValue.text) return newValue;
    return newValue.copyWith(
      text: capitalized,
      selection: capitalized.length == newValue.text.length
          ? newValue.selection
          : TextSelection.collapsed(offset: capitalized.length),
    );
  }
}

/// Input checks shared by the auth screens. Each returns an error message, or
/// null when the value is fine.
abstract class Validators {
  Validators._();

  static const int minPasswordLength = 8;
  static const int nameMaxLength = 80;
  static const int bookTitleMaxLength = 200;
  static const int authorMaxLength = 200;

  /// Largest book file the app accepts (50 MB).
  static const int maxBookFileBytes = 50 * 1024 * 1024;

  static final RegExp _emailPattern =
      RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)*\.[a-zA-Z]{2,}$');

  /// The special characters that satisfy the password rule. Shown to the user
  /// on the password screens, so the rule and the hint always match.
  static const String specialCharacters = r'!@#$%^&*-_+=?.,';

  /// [specialCharacters] spaced out for display, e.g. "! @ # $ ...". The
  /// spaces are non-breaking so the list stays together when the line wraps.
  static String get specialCharactersDisplay =>
      specialCharacters.split('').join(' ');

  // \p{Lu} is any uppercase letter, in any language.
  static final RegExp _hasUppercase = RegExp(r'\p{Lu}', unicode: true);
  static final RegExp _hasDigit = RegExp(r'\d');
  // Every character is escaped so none of them can act as regex syntax.
  static final RegExp _hasSpecial = RegExp(
    '[${specialCharacters.split('').map((c) => '\\$c').join()}]',
  );

  /// Hint shown under the new-password fields.
  static String get passwordHint =>
      'Use 8 or more characters with an uppercase letter, a number and a '
      'special character ($specialCharactersDisplay).';

  static String? email(String value) {
    final email = value.trim();
    if (email.isEmpty) return 'Email cannot be empty';
    if (!_emailPattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  /// For logging in: only checks that something was typed, so accounts keep
  /// working even if the password rules ever change.
  static String? passwordRequired(String value) {
    if (value.isEmpty) return 'Password cannot be empty';
    return null;
  }

  /// For choosing a new password: at least 8 characters, with an uppercase
  /// letter, a number and a special character.
  static String? newPassword(String value) {
    if (value.isEmpty) return 'Password cannot be empty';
    if (value.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters';
    }
    if (!_hasUppercase.hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!_hasDigit.hasMatch(value)) {
      return 'Password must contain at least one number';
    }
    if (!_hasSpecial.hasMatch(value)) {
      return 'Password must contain at least one special character '
          '($specialCharactersDisplay)';
    }
    return null;
  }

  /// For a person's name. Expects the value already trimmed. The length limit
  /// matches the database, which counts characters, not bytes.
  static String? name(String value) {
    if (value.isEmpty) return 'Name cannot be empty';
    if (value.runes.length > nameMaxLength) {
      return 'Name must be $nameMaxLength characters or fewer';
    }
    return null;
  }

  static String? bookTitle(String value) {
    if (value.isEmpty) return 'Title cannot be empty';
    if (value.runes.length > bookTitleMaxLength) {
      return 'Title must be $bookTitleMaxLength characters or fewer';
    }
    return null;
  }

  static String? author(String value) {
    if (value.isEmpty) return 'Author cannot be empty';
    if (value.runes.length > authorMaxLength) {
      return 'Author must be $authorMaxLength characters or fewer';
    }
    return null;
  }

  /// A year such as 1929: digits only, from 1 up to the current year.
  static String? firstPublishedYear(String value, {int? currentYear}) {
    if (value.isEmpty) return 'Enter the year it was first published';
    final latest = currentYear ?? DateTime.now().year;
    final year = RegExp(r'^\d{1,4}$').hasMatch(value) ? int.parse(value) : 0;
    if (year < 1 || year > latest) {
      return 'Enter a year between 1 and $latest';
    }
    return null;
  }

  /// A book file must be a non-empty PDF of at most [maxBookFileBytes].
  static String? pdfFile({required String name, required int sizeBytes}) {
    if (!name.toLowerCase().endsWith('.pdf')) {
      return 'Only PDF files can be added';
    }
    if (sizeBytes <= 0) return 'That file is empty';
    if (sizeBytes > maxBookFileBytes) return 'That file is larger than 50 MB';
    return null;
  }

  static String? confirmPassword(String password, String confirmation) {
    if (confirmation.isEmpty) return 'Please confirm your password';
    if (password != confirmation) return 'Passwords do not match';
    return null;
  }
}

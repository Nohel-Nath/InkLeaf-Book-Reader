/// How the Reader turns pages.
enum ReadingMode {
  /// One page at a time; swipe sideways to flip.
  swipe('swipe'),

  /// All pages in one long column; scroll up and down.
  scroll('scroll');

  /// The value stored in the `user_settings.reading_mode` column.
  final String value;

  const ReadingMode(this.value);

  /// The mode stored as [value]. Anything unknown (or no value) is [swipe],
  /// the default.
  static ReadingMode fromValue(String? value) {
    return ReadingMode.values.firstWhere(
      (mode) => mode.value == value,
      orElse: () => ReadingMode.swipe,
    );
  }
}

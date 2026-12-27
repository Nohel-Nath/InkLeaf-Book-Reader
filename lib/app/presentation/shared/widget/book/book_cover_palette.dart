import 'package:flutter/painting.dart';

/// The gradient pairs generated covers are drawn with.
const List<(Color, Color)> _coverPalette = [
  (Color(0xFF2E3B88), Color(0xFF3FBF9E)),
  (Color(0xFF1C7ED6), Color(0xFF74C0FC)),
  (Color(0xFFD6336C), Color(0xFFFF9FB8)),
  (Color(0xFFE8590C), Color(0xFFFFC078)),
  (Color(0xFF0C8599), Color(0xFF66D9E8)),
  (Color(0xFF5F3DC4), Color(0xFFB197FC)),
  (Color(0xFF2B8A3E), Color(0xFF8CE99A)),
  (Color(0xFFC92A2A), Color(0xFFFFA8A8)),
];

/// The cover colours for a book. The same title always gets the same pair,
/// so a book keeps its look every time it is shown.
(Color, Color) coverColorsFor(String title) {
  final seed = title.runes.fold<int>(0, (sum, rune) => sum + rune);
  return _coverPalette[seed % _coverPalette.length];
}

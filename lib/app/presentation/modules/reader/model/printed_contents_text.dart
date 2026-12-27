part of 'printed_contents_reader.dart';

// Reading the lines of text off a page, letter by letter.

/// The lines of text on [page], top to bottom, each cut into pieces from
/// left to right.
///
/// This works from the position of every single letter, not from the
/// pieces of text the PDF stores, because those can be tall columns (the
/// section numbers, the page numbers) that cover several lines at once.
Future<List<_TextLine>> _loadLines(PdfPage page) async {
  final text = await page.loadStructuredText();
  final full = text.fullText;
  final rects = text.charRects;

  final glyphs = <_Glyph>[];
  for (var i = 0; i < math.min(full.length, rects.length); i++) {
    final char = full[i];
    final rect = rects[i];
    if (char.trim().isEmpty || rect.isEmpty) continue;
    glyphs.add(_Glyph(char, rect));
  }
  if (glyphs.isEmpty) return const [];

  final heights = glyphs.map((glyph) => glyph.rect.height).toList()..sort();
  final unit = math.max(heights[heights.length ~/ 2], 1.0);

  // Letters whose middles are about level are on one line.
  glyphs.sort((a, b) => b.mid.compareTo(a.mid));
  final groups = <List<_Glyph>>[];
  var midSum = 0.0;
  for (final glyph in glyphs) {
    if (groups.isNotEmpty &&
        (midSum / groups.last.length - glyph.mid).abs() <= unit * 0.45) {
      groups.last.add(glyph);
      midSum += glyph.mid;
    } else {
      groups.add([glyph]);
      midSum = glyph.mid;
    }
  }

  final lines = <_TextLine>[];
  for (final group in groups) {
    final mid =
        group.fold<double>(0, (sum, glyph) => sum + glyph.mid) / group.length;
    group.sort((a, b) => a.rect.left.compareTo(b.rect.left));
    final pieces = <String>[];
    var buffer = StringBuffer(group.first.char);
    var right = group.first.rect.right;
    var lastGap = 0.0;
    for (final glyph in group.skip(1)) {
      final gap = glyph.rect.left - right;
      if (gap > unit * _pieceGap) {
        pieces.add(buffer.toString());
        buffer = StringBuffer(glyph.char);
        lastGap = gap;
      } else {
        if (gap > unit * _wordGap) buffer.write(' ');
        buffer.write(glyph.char);
      }
      right = math.max(right, glyph.rect.right);
    }
    pieces.add(buffer.toString());
    lines.add(_TextLine(pieces, group.first.rect.left, lastGap, unit, mid));
  }
  return lines;
}

part of 'printed_contents_reader.dart';

// The small value types the contents reader passes around.

/// One letter on a page and where it sits.
class _Glyph {
  final String char;
  final PdfRect rect;

  _Glyph(this.char, this.rect);

  double get mid => (rect.top + rect.bottom) / 2;
}

/// One line of text on a page: its pieces from left to right.
class _TextLine {
  final List<String> parts;

  /// Where the line starts, from the left edge of the page.
  final double left;

  /// The space before the last piece.
  final double lastGap;

  /// The usual height of a letter on the page; distances are judged by it.
  final double unit;

  /// The height of the middle of the line on the page (higher is nearer the
  /// top).
  final double mid;

  _TextLine(this.parts, this.left, this.lastGap, this.unit, this.mid);

  String get text => parts.join(' ');
}

/// A contents line as printed: its title, the printed page and where it starts.
class _Entry {
  final String title;

  /// Null for a heading with no page of its own, until it is filled in.
  final int? printedPage;
  final double left;

  /// True for a Part or Chapter line that has no page number printed on it.
  final bool isHeading;

  _Entry(this.title, this.printedPage, this.left, {this.isHeading = false});

  _Entry withPage(int page) => _Entry(title, page, left, isHeading: isHeading);

  _Entry withTitle(String value) =>
      _Entry(value, printedPage, left, isHeading: isHeading);
}

/// A line cut into its title and page.
class _Split {
  /// Null for a line of nothing but a page number.
  final String? title;
  final int? page;

  /// True for a line pointing to a Roman-numeral page, which is left out.
  final bool skip;

  const _Split(this.title, this.page) : skip = false;

  const _Split.skip()
      : title = null,
        page = null,
        skip = true;
}

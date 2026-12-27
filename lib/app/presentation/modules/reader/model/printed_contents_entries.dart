part of 'printed_contents_reader.dart';

// Turning the lines of the contents page into entries.

/// The contents lines on one page of text. A heading with no page of its own
/// has a null page, which [_fillHeadingPages] fills in later.
List<_Entry> _parseEntries(List<_TextLine> lines) {
  final entries = <_Entry>[];

  // The usual distance from one line to the next on this page. A title that
  // wraps onto a second line sits that close; a heading stands further off.
  final gaps = <double>[
    for (var i = 1; i < lines.length; i++) lines[i - 1].mid - lines[i].mid,
  ]..sort();
  final spacing = gaps.isEmpty ? 0.0 : gaps[gaps.length ~/ 2];
  if (_trace) {
    debugPrint('[Pages] contents page: ${lines.length} lines, usual line '
        'distance ${spacing.toStringAsFixed(1)}');
  }

  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    final text = line.text.trim();
    void note(String what) {
      if (_trace) {
        debugPrint('[Pages]   [${line.parts.join(' | ')}] '
            '(left ${line.left.toStringAsFixed(0)}) -> $what');
      }
    }

    if (_isNoise(text)) {
      note('ignored (folio, running head or dots)');
      continue;
    }
    final close = index > 0 &&
        spacing > 0 &&
        lines[index - 1].mid - line.mid <= spacing * _wrapSpacing;

    final split = _split(line);
    if (split == null) {
      // A line with no page: a Part or Chapter heading, or the first line
      // of a title that carries on below.
      final title = _clean(text);
      if (title.length < 3) {
        note('ignored (too short)');
        continue;
      }
      final last = entries.isEmpty ? null : entries.last;
      if (_startsNewEntry(title)) {
        note('heading with its label');
        entries.add(
          _Entry(
            title,
            null,
            line.left,
            // "Section 3: ..." is a section whose page is on the next
            // line, not a heading.
            isHeading: !_sectionLabel.hasMatch(title),
          ),
        );
      } else if (last != null && _carriesOn(last, line, close: close)) {
        note('carries on "${last.title}"');
        entries[entries.length - 1] = last.withTitle('${last.title} $title');
      } else {
        // A plain title standing on its own with no page: a heading whose
        // "Chapter 12" or "PART IV" label is not in the book's text.
        note('plain heading, no label in the text (close to line above: '
            '$close)');
        entries.add(_Entry(title, null, line.left, isHeading: true));
      }
      continue;
    }

    if (split.skip) {
      note('skipped (points to a Roman-numeral page)');
      continue;
    }

    final title = split.title;
    if (title == null) {
      // Only a page number: it belongs to the line above, if that has none.
      final last = entries.isEmpty ? null : entries.last;
      if (last != null && last.printedPage == null) {
        note('page ${split.page} for "${last.title}"');
        entries[entries.length - 1] = last.withPage(split.page!);
      } else {
        note('lone number ${split.page}, ignored');
      }
      continue;
    }

    final cleaned = _clean(title);
    if (cleaned.length < 2) continue;
    final last = entries.isEmpty ? null : entries.last;
    if (last != null &&
        !_startsNewEntry(cleaned) &&
        _carriesOn(last, line, close: close)) {
      // The end of a title that began on the line above.
      note('end of "${last.title}", page ${split.page}');
      entries[entries.length - 1] =
          last.withTitle('${last.title} $cleaned').withPage(split.page!);
    } else {
      note('entry "$cleaned", page ${split.page}');
      entries.add(_Entry(cleaned, split.page, line.left));
    }
  }
  return entries;
}

/// Whether a page with only a few contents lines is the short last page of
/// the list (a book whose contents spill two lines onto one more page)
/// rather than the start of the book. It is when the page is made of
/// nothing else, every line has a page, and the pages carry on from where
/// the list so far stopped.
bool _isShortLastPage(
  List<_TextLine> pageLines,
  List<_Entry> found,
  List<_Entry> before,
) {
  if (found.isEmpty || before.isEmpty) return false;
  if (pageLines.length > found.length + 2) return false;
  if (found.any((entry) => entry.printedPage == null)) return false;
  final previous = before.lastWhere((entry) => entry.printedPage != null,
      orElse: () => before.last,);
  final previousPage = previous.printedPage;
  if (previousPage == null) return false;
  var last = previousPage;
  for (final entry in found) {
    if (entry.printedPage! < last) return false;
    last = entry.printedPage!;
  }
  return true;
}

/// A heading with no page of its own points to the page of the first line
/// after it. A heading with nothing after it is dropped.
List<_Entry> _fillHeadingPages(List<_Entry> entries) {
  final filled = <_Entry>[];
  int? nextPage;
  for (final entry in entries.reversed) {
    final page = entry.printedPage ?? nextPage;
    if (page == null) continue;
    nextPage = page;
    filled.add(entry.withPage(page));
  }
  return filled.reversed.toList();
}

/// Folios, running heads and runs of dots, which are not contents lines.
bool _isNoise(String text) {
  // A line of nothing but a number can be the page number of the title above.
  if (_digits.hasMatch(text)) return false;
  if (text.length < 2) return true;
  if (_leader.hasMatch(text) || _roman.hasMatch(text)) return true;
  // "xiv CONTENTS" at the top of a page.
  final words = text.split(' ').where(
        (word) => !_digits.hasMatch(word) && !_roman.hasMatch(word),
      );
  return _heading.hasMatch(words.join(' '));
}

/// Splits a line into its title and the page it points to. Null when the
/// line has no page number. A line pointing to a page printed in Roman
/// numerals (the preface, say) is marked to be skipped.
_Split? _split(_TextLine line) {
  final parts = [...line.parts];

  // The page number as its own piece at the right end of the line.
  if (parts.length >= 2) {
    final last = parts.last;
    final number = _pageOf(last);
    if (number != null || _roman.hasMatch(last)) {
      parts.removeLast();
      var hadLeader = false;
      while (parts.isNotEmpty && _leader.hasMatch(parts.last)) {
        parts.removeLast();
        hadLeader = true;
      }
      if (parts.isNotEmpty &&
          (hadLeader || line.lastGap > line.unit * _columnGap)) {
        return number != null
            ? _Split(parts.join(' '), number)
            : const _Split.skip();
      }
    }
  }

  // Dots running into the page number inside one piece of text.
  final leader = _leaderThenPage.firstMatch(line.text);
  final leaderPage = leader == null ? null : _pageOf(leader.group(2)!);
  if (leader != null && leaderPage != null) {
    return _Split(leader.group(1)!, leaderPage);
  }

  // A line of nothing but a number.
  if (line.parts.length == 1 && _digits.hasMatch(line.text)) {
    return _Split(null, int.parse(line.text));
  }
  return null;
}

bool _startsNewEntry(String text) =>
    _numbering.hasMatch(text) ||
    _chapterWord.hasMatch(text) ||
    _sectionLabel.hasMatch(text);

String _clean(String title) => _closeUpLetters(
      title
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(_trailingLeader, '')
          .trim()
          .replaceFirstMapped(
            _spacedLabelNumber,
            (m) => '${m.group(1)}${m.group(2)!.replaceAll(' ', '')}',
          ),
    );

/// Whether [line] carries on the title of [last], which has no page yet.
/// A Chapter title that wraps ("Chapter 19: ... Labour-Power into" and
/// then "Wages ... 377") carries on when the next line starts at the same
/// indent. A Part heading never carries on, and a Chapter heading followed
/// by an indented line is a heading with entries under it.
bool _carriesOn(_Entry last, _TextLine line, {required bool close}) {
  if (last.printedPage != null || !close) return false;
  if (!_chapterWord.hasMatch(last.title)) return true;
  return !_partWord.hasMatch(last.title) &&
      (line.left - last.left).abs() <= _indentStep;
}

/// A page number, or null. The book's text may print "110" as "1 10", so
/// digits with single spaces between them are one number (of up to four
/// digits).
int? _pageOf(String text) {
  if (!_spacedDigits.hasMatch(text)) return null;
  final compact = text.replaceAll(' ', '');
  return compact.length > 4 ? null : int.parse(compact);
}

/// Joins letters the scan spaced out: "L i n e s" becomes "Lines", "S ome"
/// becomes "Some", "A n gles" becomes "Angles". Words made of single letters
/// that really are words ("a", "I") are left alone.
String _closeUpLetters(String text) {
  final tokens = text.split(' ');
  bool isLetter(String token) => _oneLetter.hasMatch(token);
  bool startsLower(String token) => _lowerStart.hasMatch(token);

  final out = <String>[];
  var i = 0;
  while (i < tokens.length) {
    // Three or more single letters in a row: "M a t r i c e s".
    var run = i;
    while (run < tokens.length && isLetter(tokens[run])) {
      run++;
    }
    if (run - i >= 3) {
      out.add(tokens.sublist(i, run).join());
      i = run;
      continue;
    }
    // A capital, a small letter and the rest: "A n gles".
    if (i + 2 < tokens.length &&
        isLetter(tokens[i]) &&
        tokens[i] == tokens[i].toUpperCase() &&
        isLetter(tokens[i + 1]) &&
        tokens[i + 1] == tokens[i + 1].toLowerCase() &&
        startsLower(tokens[i + 2])) {
      out.add('${tokens[i]}${tokens[i + 1]}${tokens[i + 2]}');
      i += 3;
      continue;
    }
    // A capital cut off from its word: "S ome", "G eometry".
    if (i + 1 < tokens.length &&
        isLetter(tokens[i]) &&
        tokens[i] == tokens[i].toUpperCase() &&
        tokens[i] != 'A' &&
        tokens[i] != 'I' &&
        startsLower(tokens[i + 1]) &&
        tokens[i + 1].length >= 3) {
      out.add('${tokens[i]}${tokens[i + 1]}');
      i += 2;
      continue;
    }
    out.add(tokens[i]);
    i++;
  }
  return out.join(' ');
}

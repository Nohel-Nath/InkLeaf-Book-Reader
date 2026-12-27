part of 'printed_contents_reader.dart';

// Working out chapter and section labels, and how deep each line sits.

/// The text of a scan can leave out the "Chapter 12" and "PART IV" labels and
/// the section numbers on some of its pages, though they are printed there.
/// Where the contents start with them and then stop, they are worked out by
/// counting on from the last one: the next heading is the next chapter (or
/// the next part, if it is in capitals and the book has parts), and a line
/// under a chapter is its next section.
List<_Entry> _inferLabels(List<_Entry> entries) {
  var chapter = 0;
  var parts = 0;
  var section = 0;
  var inChapter = false;
  var worked = 0;

  final result = <_Entry>[];
  for (final entry in entries) {
    var title = entry.title;
    final chapterNumber = _chapterNumber.firstMatch(title);
    final sectionNumber = _sectionNumber.firstMatch(title);

    if (chapterNumber != null) {
      chapter = int.parse(chapterNumber.group(1)!);
      section = 0;
      inChapter = true;
    } else if (_chapterWord.hasMatch(title)) {
      if (_partWord.hasMatch(title)) parts++;
      section = 0;
      inChapter = true;
    } else if (sectionNumber != null) {
      section = int.parse(sectionNumber.group(1)!);
    } else if (_sectionLabel.hasMatch(title)) {
      // Already labelled "Section 3: ...": leave it as printed.
    } else if (_backMatter.hasMatch(title)) {
      inChapter = false;
    } else if (chapter > 0 && entry.isHeading) {
      if (parts > 0 && _isAllCaps(title)) {
        parts++;
        title = 'PART ${_romanNumeral(parts)} $title';
      } else {
        chapter++;
        title = 'Chapter $chapter $title';
        section = 0;
        inChapter = true;
      }
    } else if (chapter > 0 && inChapter) {
      section++;
      title = '$section $title';
    }

    if (title != entry.title) worked++;
    result.add(title == entry.title ? entry : entry.withTitle(title));
  }
  if (worked > 0) {
    debugPrint('[Pages] printed contents: worked out the label or number '
        'of $worked lines the text left out');
  }
  return result;
}

bool _isAllCaps(String text) =>
    _anyLetter.hasMatch(text) && text == text.toUpperCase();

String _romanNumeral(int number) {
  const numerals = [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
    'XIII',
    'XIV',
    'XV',
    'XVI',
    'XVII',
    'XVIII',
    'XIX',
    'XX',
  ];
  return number >= 1 && number <= numerals.length
      ? numerals[number - 1]
      : '$number';
}

/// 0 for "1" or "1.", 1 for "1.2", 2 for "1.2.3". Null when the title has
/// no number in front.
int? _numberingDepth(String title) {
  final match = _numbering.firstMatch(title);
  if (match == null) return null;
  return '.'.allMatches(match.group(1)!).length;
}

/// Gives each left edge its indent level (0, 1 or 2), where lines that start
/// further right are deeper. Used only for books with no chapter words or
/// numbers to go by.
int Function(double left) _indentRanks(List<_Entry> entries) {
  final lefts = entries.map((entry) => entry.left).toList()..sort();
  final starts = <double>[];
  for (final left in lefts) {
    if (starts.isEmpty || left - starts.last > _indentStep) starts.add(left);
  }
  return (left) {
    var rank = 0;
    for (var i = 0; i < starts.length; i++) {
      if (left + _indentStep >= starts[i]) rank = i;
    }
    return math.min(rank, 2);
  };
}

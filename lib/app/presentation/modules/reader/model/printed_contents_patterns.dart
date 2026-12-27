part of 'printed_contents_reader.dart';

// The tuning numbers and patterns the contents reader works with.

/// How many pages from the front are searched for the "Contents" heading.
const int _frontPagesToSearch = 30;

/// How many pages a contents list may run over.
const int _contentsPagesToRead = 5;

/// A page after the first one belongs to the list only with this many lines.
const int _minLinesOnNextPage = 3;

/// Fewer lines than this is not taken for a contents list.
const int _minLines = 3;

/// How many of the first lines are used to find where the book's printed
/// page numbers start.
const int _linesToMatch = 4;

/// The most pages that may sit before the page printed as "1" (cover,
/// preface, the contents itself).
const int _maxOffset = 80;

/// How many lines at the top of a page are searched for a chapter title.
const int _headLines = 10;

// Distances are measured in letter heights, so they hold at any font size.

/// Letters this far apart (or more) have a space between them.
const double _wordGap = 0.2;

/// Letters this far apart (or more) start a new piece of the line (the
/// section number, the title, the dots, the page number).
const double _pieceGap = 0.9;

/// A page number this far from the title is a separate right-hand column.
const double _columnGap = 3;

/// Prints how every line of the contents page is read and what each row
/// becomes. Switch it off once the contents come out right.
const bool _trace = true;

/// A line this close to the one above it (as a share of the usual line
/// distance on the page) carries on the same title. Further off, it is a new
/// line of its own.
const double _wrapSpacing = 1.2;

/// Left edges closer than this (in PDF points) are the same indent.
const double _indentStep = 6;

final RegExp _heading =
    RegExp(r'^(table\s+of\s+)?contents?$', caseSensitive: false);
final RegExp _digits = RegExp(r'^\d{1,4}$');
final RegExp _spacedDigits = RegExp(r'^\d+(?: \d+)*$');
final RegExp _chapterNumber = RegExp(r'^chapter\s+(\d+)', caseSensitive: false);
final RegExp _sectionNumber = RegExp(r'^(\d+)[.)]?\s+\S');
final RegExp _partWord = RegExp(r'^part\b', caseSensitive: false);
// "Section 3: ..." is a labelled line of its own, whether or not its page
// is on the same line.
final RegExp _sectionLabel = RegExp(r'^section\s+\d', caseSensitive: false);
// "Chapter 1 1:" is "Chapter 11:" with its digits spaced out by the scan.
final RegExp _spacedLabelNumber = RegExp(
  r'^((?:chapter|section|part)\s+)(\d(?:\s\d)+)(?=\s*[:.)\-–—])',
  caseSensitive: false,
);
final RegExp _anyLetter = RegExp(r'\p{L}', unicode: true);
final RegExp _oneLetter = RegExp(r'^\p{L}$', unicode: true);
final RegExp _lowerStart = RegExp(r'^\p{Ll}', unicode: true);
final RegExp _roman = RegExp(r'^([ivxlc]{1,6}|[IVXLC]{1,6})$');
final RegExp _leader = RegExp(r'^[.…·_\s]+$');
final RegExp _leaderThenPage =
    RegExp(r'^(.*\S)\s*[.…·_]{2,}\s*(\d+(?: \d+)*)$');
final RegExp _numbering = RegExp(r'^(\d+(?:\.\d+)*)[.)]?\s+\S');
final RegExp _chapterWord = RegExp(
  r'^(chapter|part|unit|appendix|book|interlude)\b',
  caseSensitive: false,
);
// The lines that follow the chapters: they are not part of the last one.
final RegExp _backMatter = RegExp(
  r'^(index|bibliography|glossary|references|answers|solutions|notes|epilogue|afterword)\b',
  caseSensitive: false,
);
final RegExp _keyPrefix = RegExp(
  r'^((chapter|part|unit|section)\s+\d+[.:)\-–—]*\s*|\d+(\.\d+)*[.)]?\s*)',
  caseSensitive: false,
);
final RegExp _notKeyChar = RegExp(r'[^\p{L}\p{N}]', unicode: true);
final RegExp _trailingLeader = RegExp(r'[\s.…·_\-]+$');

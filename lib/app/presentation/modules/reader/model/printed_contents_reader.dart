import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

part 'printed_contents_entries.dart';
part 'printed_contents_labels.dart';
part 'printed_contents_models.dart';
part 'printed_contents_offset.dart';
part 'printed_contents_patterns.dart';
part 'printed_contents_text.dart';

/// One line of a contents list read from the pages of a book.
typedef PrintedContentsLine = ({String title, int page, int depth});

/// Reads a book's contents list from its printed "Contents" page, for PDFs
/// that have no built-in outline (bookmarks).
///
/// It looks for a page headed "Contents" near the front, reads its lines
/// ("1 The integers ..... 5"), works out which lines are chapters and which
/// are sections, and turns the printed page numbers into PDF page numbers.
/// A heading with no page of its own ("Chapter 1 Numbers") gets the page of
/// its first section. It cannot read a scanned book, where the pages are only
/// pictures, and it answers with an empty list whenever it is not sure.
class PrintedContentsReader {
  const PrintedContentsReader._();

  /// The contents list of [document], or an empty list when its printed
  /// contents cannot be read with confidence.
  static Future<List<PrintedContentsLine>> read(PdfDocument document) async {
    final watch = Stopwatch()..start();
    try {
      return await _read(document, watch);
    } catch (error) {
      debugPrint('[Pages] could not read the printed contents: $error');
      return const [];
    }
  }

  static Future<List<PrintedContentsLine>> _read(
    PdfDocument document,
    Stopwatch watch,
  ) async {
    final pageCount = document.pages.length;
    final cache = <int, List<_TextLine>>{};

    Future<List<_TextLine>> linesOf(int index) async {
      final cached = cache[index];
      if (cached != null) return cached;
      return cache[index] = await _loadLines(document.pages[index]);
    }

    // 1. The page headed "Contents".
    var contentsStart = -1;
    for (var i = 0; i < math.min(pageCount, _frontPagesToSearch); i++) {
      final lines = await linesOf(i);
      if (lines.take(6).any((line) => _heading.hasMatch(line.text))) {
        contentsStart = i;
        break;
      }
    }
    if (contentsStart < 0) {
      debugPrint('[Pages] printed contents: no "Contents" page found');
      return const [];
    }

    // 2. Its lines, carrying on to the next pages while they still look like
    // contents.
    var entries = <_Entry>[];
    var contentsEnd = contentsStart;
    for (var i = contentsStart;
        i < math.min(pageCount, contentsStart + _contentsPagesToRead);
        i++) {
      final pageLines = await linesOf(i);
      final found = _parseEntries(pageLines);
      // Only lines with a page number of their own prove a page is still the
      // contents. The text of the first page of the book is full of lines with
      // no page number that look like headings, and it must not be taken for
      // the list.
      final withPage = found.where((entry) => entry.printedPage != null).length;
      if (i > contentsStart &&
          withPage < _minLinesOnNextPage &&
          !_isShortLastPage(pageLines, found, entries)) {
        break;
      }
      entries.addAll(found);
      contentsEnd = i;
    }
    entries = _fillHeadingPages(entries);
    if (entries.length < _minLines) {
      debugPrint('[Pages] printed contents: only ${entries.length} lines '
          'on page ${contentsStart + 1}');
      return const [];
    }
    debugPrint('[Pages] printed contents: ${entries.length} lines on pages '
        '${contentsStart + 1}-${contentsEnd + 1}, first ones: '
        '${entries.take(6).map((e) => '"${e.title}" (${e.printedPage})').join(', ')}');

    // 3. From printed page numbers to PDF page numbers.
    final offset = await _findOffset(
      entries: entries,
      contentsEnd: contentsEnd,
      pageCount: pageCount,
      linesOf: linesOf,
    );
    if (offset == null) {
      debugPrint('[Pages] printed contents: ${entries.length} lines read but '
          'their pages could not be matched to the book');
      return const [];
    }

    // 4. Chapters and sections.
    entries = _inferLabels(entries);
    final structured = entries.any((entry) => _startsNewEntry(entry.title));
    final indents = _indentRanks(entries);
    var inChapter = false;
    final result = <PrintedContentsLine>[];
    for (final entry in entries) {
      final numbered = _numberingDepth(entry.title);
      final int depth;
      if (_chapterWord.hasMatch(entry.title)) {
        depth = 0;
        inChapter = true;
      } else if (_sectionLabel.hasMatch(entry.title)) {
        // "Section 3: ..." sits under its chapter.
        depth = inChapter ? 1 : 0;
      } else if (numbered != null) {
        // "1 Distance" under a chapter is a section of it.
        depth = numbered + (inChapter ? 1 : 0);
      } else if (entry.isHeading) {
        // A plain heading whose "Chapter 12" label is not in the book's text.
        depth = 0;
        inChapter = true;
      } else if (inChapter && !_backMatter.hasMatch(entry.title)) {
        // A plain line under a heading is a section of it, even when its
        // number is not in the book's text.
        depth = 1;
      } else {
        if (_backMatter.hasMatch(entry.title)) inChapter = false;
        // In a book with chapters or numbers, a plain line ("Index",
        // "Preface") stands at the top level. Otherwise only the indent tells.
        depth = structured ? 0 : indents(entry.left);
      }
      final page = (entry.printedPage! + offset).clamp(1, pageCount).toInt();
      if (_trace) {
        debugPrint('[Pages] row ${result.length + 1}: '
            '${depth > 0 ? '    ' : ''}${entry.title} '
            '(printed ${entry.printedPage}, PDF $page, '
            '${depth > 0 ? 'sub' : 'top'}${entry.isHeading ? ', heading' : ''})');
      }
      result.add((title: entry.title, page: page, depth: depth));
    }
    debugPrint('[Pages] printed contents: ${result.length} lines, printed '
        'page 1 is PDF page ${1 + offset}, ${watch.elapsedMilliseconds} ms');
    return result;
  }
}

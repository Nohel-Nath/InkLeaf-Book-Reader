part of 'printed_contents_reader.dart';

// Matching printed page numbers to PDF pages.

/// How many pages the printed page numbers are behind the PDF's: the cover,
/// the preface and the contents come before the page printed as 1. Found by
/// looking for the first section titles at the top of the pages they should
/// be on. Null when they cannot be found.
Future<int?> _findOffset({
  required List<_Entry> entries,
  required int contentsEnd,
  required int pageCount,
  required Future<List<_TextLine>> Function(int index) linesOf,
}) async {
  // Headings borrow the page of the line after them, so only real lines
  // are used to find the offset.
  final candidates = <({_Entry entry, String key})>[
    for (final entry in entries)
      if (!entry.isHeading)
        if (_titleKey(entry.title) case final key? when key.length >= 5)
          (entry: entry, key: key),
  ].take(_linesToMatch).toList();

  Future<bool> matches(_Entry entry, String key, int offset) async {
    final index = entry.printedPage! - 1 + offset;
    if (index <= contentsEnd || index >= pageCount) return false;
    final head = (await linesOf(index))
        .take(_headLines)
        .map((line) => line.text)
        .join()
        .toLowerCase()
        .replaceAll(_notKeyChar, '');
    return head.contains(key);
  }

  for (final candidate in candidates) {
    for (var offset = 0; offset <= _maxOffset; offset++) {
      if (!await matches(candidate.entry, candidate.key, offset)) continue;

      // One title can turn up by chance, so another one has to agree.
      final others = candidates.where(
        (other) => other.entry.printedPage != candidate.entry.printedPage,
      );
      if (others.isEmpty) return offset;
      for (final other in others) {
        if (await matches(other.entry, other.key, offset)) return offset;
      }
    }
  }
  return null;
}

/// The start of a title with its number taken off, in plain lower case
/// letters and digits, to look for on a page.
String? _titleKey(String title) {
  final key = title
      .replaceFirst(_keyPrefix, '')
      .toLowerCase()
      .replaceAll(_notKeyChar, '');
  return key.isEmpty ? null : key.substring(0, math.min(key.length, 24));
}

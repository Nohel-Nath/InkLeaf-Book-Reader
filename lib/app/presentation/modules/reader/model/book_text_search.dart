/// One place in the book where the searched text was found.
class SearchHit {
  /// The page, starting at 1.
  final int page;

  /// The words just before the match, shortened with "…" when cut.
  final String before;

  /// The match itself, as it is written in the book.
  final String match;

  /// The words just after the match, shortened with "…" when cut.
  final String after;

  const SearchHit({
    required this.page,
    required this.before,
    required this.match,
    required this.after,
  });
}

/// Finds text in the text of one page. No Flutter and no PDF code, so it can
/// be tested on its own.
class BookTextSearch {
  BookTextSearch._();

  /// Fewest letters a search needs before it starts.
  static const int minQueryLength = 2;

  /// How much text is kept on each side of a match for the snippet.
  static const int snippetContext = 40;

  static final RegExp _spaces = RegExp(r'\s+');

  /// [text] with every run of spaces, tabs and line breaks turned into one
  /// space, and no space at either end.
  static String normalize(String text) => text.replaceAll(_spaces, ' ').trim();

  /// Every place [query] is found in [pageText], in reading order. Upper and
  /// lower case do not matter and line breaks count as spaces. Matches do not
  /// overlap. A query shorter than [minQueryLength] finds nothing.
  static List<SearchHit> findInPage({
    required int page,
    required String pageText,
    required String query,
  }) {
    final needle = normalize(query).toLowerCase();
    if (needle.length < minQueryLength) return const [];

    final flat = normalize(pageText);
    final lower = flat.toLowerCase();
    if (lower.isEmpty) return const [];
    // A few letters change length when lower-cased, which would put the
    // positions found in [lower] in the wrong place in [flat]. The snippet is
    // then cut from the lower-case text instead.
    final source = lower.length == flat.length ? flat : lower;

    final hits = <SearchHit>[];
    var from = 0;
    while (true) {
      final index = lower.indexOf(needle, from);
      if (index < 0) break;
      final end = index + needle.length;
      final start = index - snippetContext < 0 ? 0 : index - snippetContext;
      final stop = end + snippetContext > source.length
          ? source.length
          : end + snippetContext;
      hits.add(
        SearchHit(
          page: page,
          before: (start > 0 ? '…' : '') + source.substring(start, index),
          match: source.substring(index, end),
          after:
              source.substring(end, stop) + (stop < source.length ? '…' : ''),
        ),
      );
      from = end;
    }
    return hits;
  }
}

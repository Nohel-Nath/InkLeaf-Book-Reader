import 'package:inkleaf/app/domain/entities/ask_book_request.dart';

/// Chooses which pages of the book are sent with a question. No Flutter code,
/// so it can be tested on its own.
class ChatContextBuilder {
  ChatContextBuilder._();

  /// Most text sent with one question.
  static const int defaultMaxChars = 250000;

  /// "page 30" or "Pages 30" in a question or an answer.
  static final RegExp pageMention =
      RegExp(r'\bpages?\s+(\d{1,5})', caseSensitive: false);

  /// A page, and optionally a second one after "to", "through", "-", "and"
  /// or a comma: "page 12", "pages 12 to 14", "page 12-14", "pages 3 and 7".
  static final RegExp _namedPages = RegExp(
    r'\bpages?\s+(\d{1,5})(?:\s*(to|through|and|[-–,])\s*(?:pages?\s+)?(\d{1,5}))?',
    caseSensitive: false,
  );

  /// The longest run of pages that "12 to 14" is read as.
  static const int maxRange = 30;

  /// The pages [question] asks about, in the order it names them. A range
  /// ("pages 12 to 14") names every page in it, up to [maxRange] pages.
  static List<int> mentionedPages(String question) {
    final pages = <int>[];
    for (final match in _namedPages.allMatches(question)) {
      final first = int.parse(match.group(1)!);
      final joiner = match.group(2)?.toLowerCase();
      final secondText = match.group(3);
      final second = secondText == null ? null : int.parse(secondText);
      final isRange = joiner == 'to' ||
          joiner == 'through' ||
          joiner == '-' ||
          joiner == '–';
      if (second != null &&
          isRange &&
          second >= first &&
          second - first < maxRange) {
        for (var page = first; page <= second; page++) {
          pages.add(page);
        }
      } else {
        pages.add(first);
        if (second != null) pages.add(second);
      }
    }
    return pages;
  }

  /// The pages to send. The whole book when it fits in [maxChars]. A longer
  /// book sends the pages the question names, then the ones around
  /// [currentPage], until the limit is reached. [pageTexts] holds page 1 first.
  static List<BookPageText> build({
    required List<String> pageTexts,
    required int currentPage,
    required String question,
    int maxChars = defaultMaxChars,
  }) {
    final total = pageTexts.fold<int>(0, (sum, text) => sum + text.length);
    final order = <int>[];
    if (total <= maxChars) {
      for (var page = 1; page <= pageTexts.length; page++) {
        order.add(page);
      }
    } else {
      final seen = <int>{};
      void add(int page) {
        if (page >= 1 && page <= pageTexts.length && seen.add(page)) {
          order.add(page);
        }
      }

      // The pages the question names come first, then the ones beside them.
      final named = mentionedPages(question);
      for (final page in named) {
        add(page);
      }
      for (final page in named) {
        add(page - 1);
        add(page + 1);
      }
      add(currentPage);
      for (var step = 1; step < pageTexts.length; step++) {
        add(currentPage - step);
        add(currentPage + step);
      }
    }

    final chosen = <int>[];
    var used = 0;
    for (final page in order) {
      final length = pageTexts[page - 1].length;
      if (used + length > maxChars) break;
      used += length;
      chosen.add(page);
    }
    chosen.sort();
    return [
      for (final page in chosen)
        if (pageTexts[page - 1].trim().isNotEmpty)
          BookPageText(page: page, text: pageTexts[page - 1]),
    ];
  }
}

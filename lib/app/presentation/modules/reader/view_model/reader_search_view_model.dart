import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/page_text_loader.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/book_text_search.dart';

/// Where a search is at.
enum SearchStatus {
  /// Nothing typed yet, or too little.
  idle,

  /// Pages are being read; results so far are already shown.
  searching,

  /// Every page was read.
  done,

  /// Every page was read and none had any text (a scanned book).
  noText,

  /// The book's text could not be read.
  failed,
}

/// Searches the text of the open book, page by page, for the Search screen.
class ReaderSearchViewModel extends ViewModel {
  /// How long typing must pause before a search starts.
  Duration debounce = const Duration(milliseconds: 300);

  /// How many results show at first, and how many each "Show more" adds.
  static const int pageSize = 10;

  /// Results and progress are published after this many pages.
  static const int _batch = 8;

  /// The text in the search box. Owned here so it survives rebuilds.
  final TextEditingController searchController = TextEditingController();

  late final MutableState<SearchStatus> status =
      createMutableState<SearchStatus>(initialValue: SearchStatus.idle);

  /// Every match found so far, in page order.
  late final MutableState<List<SearchHit>> hits =
      createMutableState<List<SearchHit>>(initialValue: const []);

  /// How many pages have been read in the current search.
  late final MutableState<int> scannedPages =
      createMutableState<int>(initialValue: 0);

  /// How many of [hits] are shown.
  late final MutableState<int> shown =
      createMutableState<int>(initialValue: pageSize);

  int _pageCount = 0;
  PageTextLoader? _loadPageText;

  /// The text of the pages read so far, kept so that changing the search
  /// does not read the PDF again.
  final Map<int, String> _pageText = {};
  final Set<int> _unreadablePages = {};
  bool _anyText = false;

  Timer? _debounceTimer;

  /// Each new search, and closing the screen, moves this on; a search that
  /// finds it has changed stops.
  int _generation = 0;
  String _lastQuery = '';

  /// Tells the view model which book to search. Call once, before any search.
  void attach({
    required int pageCount,
    required PageTextLoader loadPageText,
  }) {
    _pageCount = pageCount;
    _loadPageText = loadPageText;
  }

  /// The number of matches found so far.
  int get matchCount => hits.value.length;

  /// The number of pages that have at least one match.
  int get matchedPageCount => {for (final hit in hits.value) hit.page}.length;

  /// Called as the reader types. Waits for a pause, then searches. Text that
  /// is too short stops any search and clears the results.
  void onQueryChanged(String text) {
    _debounceTimer?.cancel();
    if (BookTextSearch.normalize(text).length < BookTextSearch.minQueryLength) {
      _generation++;
      _lastQuery = '';
      _reset();
      return;
    }
    _debounceTimer = Timer(debounce, () => unawaited(searchNow(text)));
  }

  /// The clear (x) button.
  void clear() {
    searchController.clear();
    onQueryChanged('');
  }

  /// "Show more": reveals the next [pageSize] results.
  void showMore() => shown.value = shown.value + pageSize;

  /// Searches again for the last text, for example after a failure.
  Future<void> retry() => searchNow(_lastQuery);

  /// Reads the pages in order and collects the matches for [text], now,
  /// without waiting. A search that is still running is stopped.
  Future<void> searchNow(String text) async {
    _debounceTimer?.cancel();
    final loader = _loadPageText;
    final query = BookTextSearch.normalize(text);
    if (loader == null || query.length < BookTextSearch.minQueryLength) {
      _generation++;
      _reset();
      return;
    }

    final generation = ++_generation;
    _lastQuery = text;
    hits.value = const [];
    shown.value = pageSize;
    scannedPages.value = 0;
    status.value = SearchStatus.searching;

    final found = <SearchHit>[];
    for (var page = 1; page <= _pageCount; page++) {
      final pageText = await _textOf(page, loader);
      if (generation != _generation) return;
      found.addAll(
        BookTextSearch.findInPage(
          page: page,
          pageText: pageText,
          query: query,
        ),
      );
      if (page % _batch == 0 && page < _pageCount) {
        hits.value = List.of(found);
        scannedPages.value = page;
      }
    }

    hits.value = List.of(found);
    scannedPages.value = _pageCount;
    if (_pageCount > 0 && _unreadablePages.length == _pageCount) {
      status.value = SearchStatus.failed;
    } else if (!_anyText) {
      status.value = SearchStatus.noText;
    } else {
      status.value = SearchStatus.done;
    }
    debugPrint('[Search] "$query": ${found.length} matches, '
        '${status.value.name}');
  }

  Future<String> _textOf(int page, PageTextLoader loader) async {
    final cached = _pageText[page];
    if (cached != null) return cached;
    try {
      final text = await loader(page);
      _unreadablePages.remove(page);
      _pageText[page] = text;
      if (text.trim().isNotEmpty) _anyText = true;
      return text;
    } catch (error) {
      // One page that cannot be read does not stop the search; it is tried
      // again next time because it is not kept.
      debugPrint('[Search] could not read page $page: $error');
      _unreadablePages.add(page);
      return '';
    }
  }

  void _reset() {
    hits.value = const [];
    shown.value = pageSize;
    scannedPages.value = 0;
    status.value = SearchStatus.idle;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _generation++;
    searchController.dispose();
    super.dispose();
  }
}

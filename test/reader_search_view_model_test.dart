import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/reader_search_view_model.dart';

void main() {
  late ReaderSearchViewModel vm;
  late List<int> loaded;

  /// Attaches a book whose page N has the text `pages[N - 1]`.
  void attach(List<String> pages, {Future<String> Function(int page)? load}) {
    loaded = [];
    vm.attach(
      pageCount: pages.length,
      loadPageText: (page) {
        loaded.add(page);
        return load != null ? load(page) : Future.value(pages[page - 1]);
      },
    );
  }

  setUp(() {
    vm = ReaderSearchViewModel()..debounce = const Duration(milliseconds: 20);
  });

  tearDown(() => vm.dispose());

  group('ReaderSearchViewModel', () {
    test('finds matches across pages and counts them', () async {
      attach(['tea and rice', 'wheat', 'more tea, more tea']);

      await vm.searchNow('tea');

      expect(vm.status.value, SearchStatus.done);
      expect(vm.matchCount, 3);
      expect(vm.matchedPageCount, 2);
      expect([for (final hit in vm.hits.value) hit.page], [1, 3, 3]);
      expect(vm.scannedPages.value, 3);
    });

    test('a search with no match is done with no results', () async {
      attach(['rice', 'wheat']);

      await vm.searchNow('tea');

      expect(vm.status.value, SearchStatus.done);
      expect(vm.hits.value, isEmpty);
    });

    test('a book with no text on any page says it has no searchable text',
        () async {
      attach(['', '   ', '\n']);

      await vm.searchNow('tea');

      expect(vm.status.value, SearchStatus.noText);
    });

    test('a book whose pages cannot all be read has failed', () async {
      attach(['a', 'b'], load: (_) => Future.error(StateError('no file')));

      await vm.searchNow('tea');

      expect(vm.status.value, SearchStatus.failed);
    });

    test('one unreadable page does not stop the search', () async {
      attach(
        ['tea', 'x', 'tea'],
        load: (page) => page == 2
            ? Future.error(StateError('bad page'))
            : Future.value('tea'),
      );

      await vm.searchNow('tea');

      expect(vm.status.value, SearchStatus.done);
      expect(vm.matchCount, 2);
    });

    test('text shorter than two letters clears the results and goes idle',
        () async {
      attach(['tea']);
      await vm.searchNow('tea');
      expect(vm.matchCount, 1);

      vm.onQueryChanged('t');

      expect(vm.status.value, SearchStatus.idle);
      expect(vm.hits.value, isEmpty);
    });

    test('searching waits for typing to pause and runs only the last text',
        () async {
      attach(['tea', 'rice']);

      vm.onQueryChanged('ri');
      vm.onQueryChanged('ric');
      vm.onQueryChanged('rice');
      expect(vm.status.value, SearchStatus.idle);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(vm.status.value, SearchStatus.done);
      expect([for (final hit in vm.hits.value) hit.match], ['rice']);
    });

    test('a new search stops the one still running', () async {
      final firstPage = Completer<String>();
      attach(
        ['tea', 'rice'],
        load: (page) => page == 1 && !firstPage.isCompleted
            ? firstPage.future
            : Future.value(page == 1 ? 'tea' : 'rice'),
      );

      final first = vm.searchNow('tea');
      final second = vm.searchNow('rice');
      firstPage.complete('tea');
      await Future.wait([first, second]);

      expect(vm.status.value, SearchStatus.done);
      expect([for (final hit in vm.hits.value) hit.match], ['rice']);
    });

    test('a second search does not read pages it already has', () async {
      attach(['tea', 'rice']);

      await vm.searchNow('tea');
      loaded.clear();
      await vm.searchNow('rice');

      expect(loaded, isEmpty);
      expect(vm.matchCount, 1);
    });

    test('shows ten results first and ten more each time', () async {
      attach([List.filled(25, 'tea').join(' ')]);

      await vm.searchNow('tea');

      expect(vm.matchCount, 25);
      expect(vm.shown.value, ReaderSearchViewModel.pageSize);
      vm.showMore();
      expect(vm.shown.value, 20);
    });

    test('a new search starts again at ten results', () async {
      attach([List.filled(25, 'tea').join(' ')]);
      await vm.searchNow('tea');
      vm.showMore();

      await vm.searchNow('te');

      expect(vm.shown.value, ReaderSearchViewModel.pageSize);
    });

    test('clear empties the box and the results', () async {
      attach(['tea']);
      vm.searchController.text = 'tea';
      await vm.searchNow('tea');

      vm.clear();

      expect(vm.searchController.text, '');
      expect(vm.status.value, SearchStatus.idle);
      expect(vm.hits.value, isEmpty);
    });

    test('retry searches the last text again', () async {
      var fail = true;
      attach(
        ['tea'],
        load: (_) => fail ? Future.error(StateError('no')) : Future.value('tea'),
      );
      await vm.searchNow('tea');
      expect(vm.status.value, SearchStatus.failed);

      fail = false;
      await vm.retry();

      expect(vm.status.value, SearchStatus.done);
      expect(vm.matchCount, 1);
    });
  });
}

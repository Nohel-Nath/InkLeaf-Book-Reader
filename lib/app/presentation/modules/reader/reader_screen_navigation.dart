part of 'reader_screen.dart';

/// Opening the reader's other screens and sheets, and the bookmark ribbon.
extension _ReaderNavigation on _ReaderScreenState {
  /// The page indicator (for example "45 / 174"): opens the Go to page sheet
  /// and, if a page is chosen, goes straight to it.
  Future<void> _openGoToPage() async {
    if (vm.pageCount.value == 0) return;
    final page = await GoToPageSheet.show(
      context,
      currentPage: vm.currentPage.value,
      pageCount: vm.pageCount.value,
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  /// The Search button in the top bar: opens the Search screen for this book
  /// and, if a result is tapped there, goes to its page.
  Future<void> _openSearch() async {
    final filePath = vm.content.value.localPath;
    if (filePath == null || vm.pageCount.value == 0) return;
    final page = await context.pushNamed<int>(
      AppRoutes.readerSearch.name,
      extra: ReaderSearchArgs(
        filePath: filePath,
        pageCount: vm.pageCount.value,
      ),
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  /// The Pages button: opens the Pages screen for this book.
  Future<void> _openPages() async {
    final page = await context.pushNamed<int>(
      AppRoutes.readerPages.name,
      extra: ReaderPagesArgs(
        bookTitle: vm.title,
        filePath: vm.content.value.localPath ?? '',
        pageCount: vm.pageCount.value,
        currentPage: vm.currentPage.value,
        bookmarks: [
          for (final bookmark in vm.bookmarks.value)
            BookmarkEntry(
              id: bookmark.id,
              page: bookmark.page,
              label: bookmark.label,
            ),
        ],
      ),
    );
    debugPrint('[Reader] Pages screen returned $page '
        '(reader on ${vm.currentPage.value}, mounted: $mounted)');
    if (!mounted) return;
    // A bookmark may have been removed there, tapped or not.
    vm.loadBookmarks();
    if (page == null) return;
    vm.goToPage(page);
  }

  /// The Marks button: opens the Marks and notes screen for this book and, if
  /// a mark is tapped there, goes to its page.
  Future<void> _openMarks() async {
    final page = await context.pushNamed<int>(
      AppRoutes.readerMarks.name,
      extra: ReaderMarksArgs(
        bookTitle: vm.title,
        marks: draw.marks.value,
        voiceNotes: voice.notes.value,
      ),
    );
    if (!mounted || page == null) return;
    vm.goToPage(page);
  }

  /// The ribbon in the top bar: bookmarks the page being read, or takes the
  /// bookmark off.
  Future<void> _toggleBookmark() async {
    final error = await vm.toggleBookmark();
    if (mounted && error != null) showError(message: error);
  }
}

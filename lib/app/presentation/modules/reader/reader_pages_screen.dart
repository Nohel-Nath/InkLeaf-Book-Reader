import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/bookmark_entry.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/pages_tab.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/pages_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/bookmark_list.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/contents_list.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/page_thumbnail_grid.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/pages_tab_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/confirm_delete_dialog.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';

/// The Pages screen of the Reader, with three tabs: a grid of the book's
/// pages, its contents, and the reader's bookmarks.
///
/// Tapping a page, a contents line or a bookmark closes the screen and hands
/// that page back to the Reader, which goes to it. Pressing and holding a
/// bookmark removes it.
class ReaderPagesScreen extends StatefulWidget {
  /// The book's title, shown under "Pages".
  final String bookTitle;

  /// The book's PDF on the phone, used to read its contents list.
  final String filePath;
  final int pageCount;

  /// The page being read, starting at 1.
  final int currentPage;

  /// The reader's bookmarks in this book, in page order.
  final List<BookmarkEntry> bookmarks;

  const ReaderPagesScreen({
    required this.bookTitle,
    required this.filePath,
    required this.pageCount,
    required this.currentPage,
    this.bookmarks = const [],
    super.key,
  });

  @override
  State<ReaderPagesScreen> createState() => _ReaderPagesScreenState();
}

class _ReaderPagesScreenState extends ScreenState<ReaderPagesScreen> {
  late final PagesViewModel vm = factoryViewModel(PagesViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.setBookmarks(widget.bookmarks);
    vm.loadContents(
      filePath: widget.filePath,
      pageCount: widget.pageCount,
      currentPage: widget.currentPage,
    );
  }

  /// A page sheet, a contents line or a bookmark was tapped: close this screen
  /// and hand the page back to the Reader, which goes to it.
  void _selectPage(int page) {
    debugPrint(
        '[Pages] page $page tapped (reading page ${widget.currentPage})',);
    context.pop(page);
  }

  /// A bookmark was pressed and held: ask, then take it off.
  Future<void> _confirmRemove(BookmarkEntry entry) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Remove this bookmark?',
      message: '${entry.title} will be taken off your bookmarks. The page '
          'itself is not changed.',
    );
    if (!confirmed || !mounted) return;

    final error = await vm.removeBookmark(entry);
    if (mounted && error != null) showError(message: error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenAppBar(
              title: 'Pages',
              subtitle: widget.bookTitle,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: MultiStateBuilder(
                states: [vm.tab, vm.contents, vm.bookmarks],
                builder: (context, _, __) => _buildBody(context, vm.tab.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PagesTab tab) {
    final contents = vm.contents.value;
    final bookmarks = vm.bookmarks.value;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: PagesTabBar(selected: tab, onSelected: vm.selectTab),
                ),
              ),
              switch (tab) {
                PagesTab.pages => PageThumbnailGrid(
                    filePath: widget.filePath,
                    pageCount: widget.pageCount,
                    currentPage: widget.currentPage,
                    bookmarkedPages: {
                      for (final bookmark in bookmarks) bookmark.page,
                    },
                    onPageSelected: _selectPage,
                  ),
                PagesTab.contents => ContentsList(
                    entries: contents ?? const [],
                    isLoading: contents == null,
                    onPageSelected: _selectPage,
                  ),
                PagesTab.bookmarks => BookmarkList(
                    entries: bookmarks,
                    onPageSelected: _selectPage,
                    onRemove: _confirmRemove,
                  ),
              },
            ],
          ),
        ),
      ],
    );
  }
}

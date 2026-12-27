import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/book_grid_item.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/shelf_empty_view.dart';
import 'package:inkleaf/app/presentation/modules/library/view_model/library_view_model.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/book_options_sheet.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/library_search_field.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/library_sort_chips.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/no_matching_books.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/rename_book_dialog.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/sent_for_review_view.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/share_book_sheet.dart';
import 'package:inkleaf/app/presentation/modules/main/widget/bottom_nav_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/confirm_delete_dialog.dart';
import 'package:inkleaf/app/presentation/shared/widget/load_failed_view.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// The Library tab: every book the reader has uploaded, with a search box,
/// ways to order them, and a "more options" button on each.
class LibraryScreen extends StatefulWidget {
  /// Switches the main tabs, e.g. to Explore from the empty library.
  final ValueChanged<NavTab> onOpenTab;

  /// The tab showing now. Coming back to Library reloads the books, so
  /// anything uploaded or read in the meantime shows up.
  final DataState<NavTab> selectedTab;

  const LibraryScreen({
    required this.onOpenTab,
    required this.selectedTab,
    super.key,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ScreenState<LibraryScreen> {
  late final LibraryViewModel vm = factoryViewModel(LibraryViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.watchUploads();
    vm.load();
  }

  /// Opens the options for [book] and carries out the one the reader picks.
  Future<void> _onOptionsTapped(BookItem book) async {
    final action = await BookOptionsSheet.show(context, book);
    if (!mounted || action == null) return;

    switch (action) {
      case BookAction.rename:
        await _rename(book);
      case BookAction.share:
        await _share(book);
      case BookAction.stopSharing:
        await _stopSharing(book);
      case BookAction.protect:
        await _setProtected(book, isProtected: true);
      case BookAction.unprotect:
        await _setProtected(book, isProtected: false);
      case BookAction.delete:
        await _delete(book);
    }
  }

  /// Asks the reader what they are sharing, sends it for review, and tells
  /// them what happens next.
  Future<void> _share(BookItem book) async {
    final sent = await ShareBookSheet.show(context, book);
    if (!mounted || !sent) return;
    vm.load();
    await SentForReviewView.show(context);
  }

  Future<void> _stopSharing(BookItem book) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Stop sharing?',
      message: 'This takes ${book.title} out of Explore and makes it private '
          'again. Readers who started it can no longer open it, but their '
          'marks are kept in case you share it again.',
      confirmLabel: 'Stop sharing',
    );
    if (!confirmed || !mounted) return;

    showLoading();
    final error = await vm.stopSharing(book);
    if (!mounted) return;
    hideLoading();

    if (error != null) {
      showError(message: error);
      return;
    }
    vm.load();
  }

  Future<void> _setProtected(BookItem book, {required bool isProtected}) async {
    showLoading();
    final error = await vm.setProtected(book, isProtected: isProtected);
    if (!mounted) return;
    hideLoading();

    if (error != null) {
      showError(message: error);
      return;
    }
    vm.load();
  }

  /// Opens the reader, then reloads the shelf so the page just read shows.
  Future<void> _openReader(BookItem book) async {
    await context.pushNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': book.id},
    );
    if (mounted) vm.load();
  }

  Future<void> _rename(BookItem book) async {
    final renamed = await RenameBookDialog.show(context, book);
    if (mounted && renamed) vm.load();
  }

  Future<void> _delete(BookItem book) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete this book?',
      message: 'This removes ${book.title} along with your marks, notes, '
          'bookmarks and AI chats for it. If you shared it in Explore, it '
          "disappears for other readers too. You can't undo this.",
    );
    if (!confirmed || !mounted) return;

    showLoading();
    final error = await vm.delete(book);
    if (!mounted) return;
    hideLoading();

    if (error != null) {
      showError(message: error);
      return;
    }
    vm.load();
  }

  @override
  Widget build(BuildContext context) {
    return StateBuilder<NavTab>(
      state: widget.selectedTab,
      listener: (tab) {
        if (tab == NavTab.library) vm.load();
      },
      builder: (context, _, __) => _buildPage(),
    );
  }

  Widget _buildPage() {
    return Column(
      children: [
        StateBuilder<List<BookItem>?>(
          state: vm.books,
          builder: (context, _, __) =>
              ScreenAppBar(title: 'My Library', subtitle: vm.summary),
        ),
        Expanded(
          child: RefreshIndicator(
            color: brandPrimary,
            onRefresh: vm.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                dimen_18,
                dimen_4,
                dimen_18,
                dimen_24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
RiseIn(index: 0, child: CommandBuilder<List<BookItem>>(
                  state: vm.books,
                  onLoading: (_) {
                    // Reloading with books already on screen keeps showing
                    // them.
                    final loaded = vm.lastBooks;
                    if (loaded != null) return _buildContent(loaded);
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: brandPrimary),
                      ),
                    );
                  },
                  onError: (_, __) => LoadFailedView(
                    title: 'Could not load your library',
                    message: vm.loadErrorMessage,
                    onRetry: vm.load,
                  ),
                  builder: (context, books, _) => _buildContent(books ?? []),
                ),),
],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(List<BookItem> all) {
    if (all.isEmpty) {
      return ShelfEmptyView(
        onBrowseExplore: () => widget.onOpenTab(NavTab.explore),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LibrarySearchField(
            controller: vm.searchController,
            onChanged: vm.search,
          ),
        MultiStateBuilder(
            states: [vm.sort, vm.query],
            builder: (context, _, __) {
              final visible = vm.visibleBooks(all);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LibrarySortChips(
                    selected: vm.sort.value,
                    onSelected: vm.selectSort,
                  ),
                  if (visible.isEmpty)
                    NoMatchingBooks(query: vm.query.value)
                  else
                    _buildGrid(visible),
                ],
              );
            },
          ),
        const Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text(
            'Press and hold a book, or tap the dots, for more options.',
            textAlign: TextAlign.center,
            style: footHint,
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(List<BookItem> books) {
    return Padding(
      padding: const EdgeInsets.only(top: dimen_8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const columnGap = 14.0;
          final itemWidth = (constraints.maxWidth - columnGap) / 2;
          return Wrap(
            spacing: columnGap,
            runSpacing: 18,
            children: [
              for (final book in books)
                SizedBox(
                  width: itemWidth,
                  child: BookGridItem(
                    book: book,
                    onTap: () => _openReader(book),
                    showMore: true,
                    onMore: () => _onOptionsTapped(book),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

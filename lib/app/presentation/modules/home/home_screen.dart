import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/presentation/modules/home/view_model/home_view_model.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/book_grid_item.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/featured_book_card.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/home_header.dart';
import 'package:inkleaf/app/presentation/modules/home/widget/shelf_empty_view.dart';
import 'package:inkleaf/app/presentation/modules/main/widget/bottom_nav_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/load_failed_view.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// The Home tab: a greeting, the upload card, and "Recent uploads" with up to
/// five books (the reader's own first, then the admin's newest classics).
/// With no books from either source it shows an empty shelf instead.
class HomeScreen extends StatefulWidget {
  /// Switches the main tabs, e.g. to Library for "See all".
  final ValueChanged<NavTab> onOpenTab;

  /// The tab showing now. Coming back to Home reloads it, so a new name or
  /// image set in Profile, or a book renamed or deleted in Library, shows
  /// up here.
  final DataState<NavTab> selectedTab;

  const HomeScreen({
    required this.onOpenTab,
    required this.selectedTab,
    super.key,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ScreenState<HomeScreen> {
  late final HomeViewModel vm = factoryViewModel(HomeViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.watchUploads();
    vm.load();
  }

  /// Opens Add a book, then reloads the shelf in case a book was added.
  Future<void> _onUploadTapped() async {
    await context.pushNamed(AppRoutes.addBook.name);
    if (mounted) vm.load();
  }

  Future<void> _openReader(BookItem book) async {
    await context.pushNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': book.id},
    );
    if (mounted) vm.load();
  }

  @override
  Widget build(BuildContext context) {
    return StateBuilder<NavTab>(
      state: widget.selectedTab,
      listener: (tab) {
        if (tab == NavTab.home) vm.load();
      },
      builder: (context, _, __) => _buildPage(),
    );
  }

  Widget _buildPage() {
    return RefreshIndicator(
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
          RiseIn(
            index: 0,
            child: MultiStateBuilder(
              states: [vm.name, vm.avatar],
              builder: (context, _, __) => HomeHeader(
                greeting: vm.greetingAt(DateTime.now()),
                name: vm.displayName,
                initials: vm.initials,
                avatar: vm.avatar.value,
                onProfileTapped: () => widget.onOpenTab(NavTab.profile),
                onUploadTapped: _onUploadTapped,
              ),
            ),
          ),
          RiseIn(
            index: 1,
            child: CommandBuilder<List<BookItem>>(
              state: vm.books,
              onLoading: (_) {
                // Reloading with a shelf already on screen keeps showing it.
                final shelf = vm.lastShelf;
                if (shelf != null) return _buildShelfOrEmpty(shelf);
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: brandPrimary),
                  ),
                );
              },
              onError: (_, __) => LoadFailedView(
                title: 'Could not load your books',
                message: vm.loadErrorMessage,
                onRetry: vm.load,
              ),
              builder: (context, books, _) => _buildShelfOrEmpty(books ?? []),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShelfOrEmpty(List<BookItem> books) {
    if (books.isEmpty) {
      return ShelfEmptyView(
        onBrowseExplore: () => widget.onOpenTab(NavTab.explore),
      );
    }
    return _buildShelf(books);
  }

  Widget _buildShelf(List<BookItem> books) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: dimen_12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent uploads', style: dialogTitle),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onOpenTab(NavTab.library),
                child: const Text('See all', style: sectionLink),
              ),
            ],
          ),
        ),
        FeaturedBookCard(
          book: books.first,
          onTap: () => _openReader(books.first),
        ),
        if (books.length > 1) _buildGrid(books.skip(1)),
      ],
    );
  }

  Widget _buildGrid(Iterable<BookItem> rest) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const columnGap = 14.0;
          final itemWidth = (constraints.maxWidth - columnGap) / 2;
          return Wrap(
            spacing: columnGap,
            runSpacing: 18,
            children: [
              for (final book in rest)
                SizedBox(
                  width: itemWidth,
                  child: BookGridItem(
                    book: book,
                    onTap: () => _openReader(book),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

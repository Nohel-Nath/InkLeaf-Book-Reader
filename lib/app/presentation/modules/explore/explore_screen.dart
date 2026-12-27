import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_item.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_tab.dart';
import 'package:inkleaf/app/presentation/modules/explore/view_model/explore_view_model.dart';
import 'package:inkleaf/app/presentation/modules/explore/widget/explore_item_card.dart';
import 'package:inkleaf/app/presentation/modules/explore/widget/explore_sort_chips.dart';
import 'package:inkleaf/app/presentation/modules/explore/widget/explore_tab_bar.dart';
import 'package:inkleaf/app/presentation/modules/explore/widget/report_item_sheet.dart';
import 'package:inkleaf/app/presentation/modules/library/widget/library_search_field.dart';
import 'package:inkleaf/app/presentation/modules/main/widget/bottom_nav_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/load_failed_view.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// The Explore tab: free classics the admin added, and notes and writing
/// readers shared after the admin approved them.
class ExploreScreen extends StatefulWidget {
  /// The tab showing now. Coming back to Explore reloads it, so new items
  /// and the reader's progress show up.
  final DataState<NavTab> selectedTab;

  const ExploreScreen({required this.selectedTab, super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ScreenState<ExploreScreen> {
  late final ExploreViewModel vm = factoryViewModel(ExploreViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  /// Opens the reader, then reloads so the reader's progress shows.
  Future<void> _open(ExploreItem item) async {
    await context.pushNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': item.id},
    );
    if (mounted) vm.load();
  }

  Future<void> _report(ExploreItem item) async {
    final sent = await ReportItemSheet.show(context, item);
    if (!mounted || !sent) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Thanks. Our team will take a look.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StateBuilder<NavTab>(
      state: widget.selectedTab,
      listener: (tab) {
        if (tab == NavTab.explore) vm.load();
      },
      builder: (context, _, __) => _buildPage(),
    );
  }

  Widget _buildPage() {
    return Column(
      children: [
        const ScreenAppBar(
          title: 'Explore',
          subtitle: 'Free classics and readers\' notes',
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
RiseIn(index: 1, child: LibrarySearchField(
                  controller: vm.searchController,
                  onChanged: vm.search,
                  hintText: 'Search Explore',
                ),),
RiseIn(index: 0, child: StateBuilder<ExploreTab>(
                  state: vm.tab,
                  builder: (context, tab, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExploreTabBar(selected: tab, onSelected: vm.selectTab),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          dimen_4,
                          dimen_10,
                          dimen_4,
                          dimen_14,
                        ),
                        child: Text(tab.caption, style: fieldHint),
                      ),
                    ],
                  ),
                ),),
RiseIn(index: 2, child: StateBuilder<ExploreSort>(
                  state: vm.sort,
                  builder: (context, sort, _) => ExploreSortChips(
                    selected: sort,
                    onSelected: vm.selectSort,
                  ),
                ),
),
RiseIn(index: 3, child: CommandBuilder<List<ExploreItem>>(
                  state: vm.items,
                  onLoading: (_) {
                    final loaded = vm.lastItems;
                    if (loaded != null) return _buildList(loaded);
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: brandPrimary),
                      ),
                    );
                  },
                  onError: (_, __) => LoadFailedView(
                    title: 'Could not load Explore',
                    message: vm.loadErrorMessage,
                    onRetry: vm.load,
                  ),
                  builder: (context, items, _) => _buildList(items ?? const []),
                ),),
],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildList(List<ExploreItem> all) {
    return MultiStateBuilder(
      states: [vm.tab, vm.sort, vm.query],
      builder: (context, _, __) {
        final visible = vm.visibleItems(all);
        if (visible.isEmpty) return _buildEmpty();
        return Column(
          children: [
            for (final item in visible)
              ExploreItemCard(
                item: item,
                onTap: () => _open(item),
                onReport: () => _report(item),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEmpty() {
    final searching = vm.query.value.trim().isNotEmpty;
    final isClassics = vm.tab.value == ExploreTab.classics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: dimen_12, vertical: 40),
      child: Column(
        children: [
          Text(
            searching ? 'Nothing found' : 'Nothing here yet',
            textAlign: TextAlign.center,
            style: dialogTitle,
          ),
          const SizedBox(height: dimen_8),
          Text(
            searching
                ? 'No ${isClassics ? 'classic' : "readers' note"} matches '
                    '"${vm.query.value.trim()}".'
                : isClassics
                    ? 'No classic books have been added yet.'
                    : "No readers' notes have been approved yet.",
            textAlign: TextAlign.center,
            style: dialogBody,
          ),
        ],
      ),
    );
  }
}

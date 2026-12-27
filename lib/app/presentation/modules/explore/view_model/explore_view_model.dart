import 'package:flutter/widgets.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/get_explore_items_use_case.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_item.dart';
import 'package:inkleaf/app/presentation/modules/explore/model/explore_tab.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class ExploreViewModel extends ViewModel {
  final GetExploreItemsUseCase _getItems = getIt<GetExploreItemsUseCase>();

  /// The text in the search box. Owned here so it survives rebuilds.
  final TextEditingController searchController = TextEditingController();

  /// Everything live in Explore. Loading, failure and the loaded list (empty
  /// when nothing is live) come through this state.
  late final CommandState<List<ExploreItem>> items =
      createCommandState<List<ExploreItem>>();

  /// The items as last loaded. A reload keeps showing them.
  List<ExploreItem>? lastItems;

  late final MutableState<ExploreTab> tab =
      createMutableState<ExploreTab>(initialValue: ExploreTab.classics);

  late final MutableState<ExploreSort> sort =
      createMutableState<ExploreSort>(initialValue: ExploreSort.newest);

  late final MutableState<String> query =
      createMutableState<String>(initialValue: '');

  void selectTab(ExploreTab value) => tab.value = value;

  void selectSort(ExploreSort value) => sort.value = value;

  void search(String text) => query.value = text;

  String get loadErrorMessage {
    final error = items.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(error);
  }

  Future<void> load() {
    return items.executeExact(
      action: () async {
        final result = await _getItems();
        return switch (result) {
          Ok(:final value) => value.map(ExploreItem.fromEntity).toList(),
          Error(:final error) => throw error,
        };
      },
      onSuccess: (loaded) => lastItems = loaded,
    );
  }

  /// The items of the chosen tab whose title, author or sharer matches the
  /// search text, in the chosen order.
  List<ExploreItem> visibleItems(List<ExploreItem> all) {
    final isClassics = tab.value == ExploreTab.classics;
    final text = query.value.trim().toLowerCase();
    final matching = all
        .where((i) => i.isClassic == isClassics)
        .where((i) => text.isEmpty || i.searchText.contains(text))
        .toList();

    switch (sort.value) {
      case ExploreSort.newest:
        matching.sort((a, b) => _newestFirst(a.publishedAt, b.publishedAt));
      case ExploreSort.mostRead:
        matching.sort((a, b) {
          final byReaders = b.readers.compareTo(a.readers);
          return byReaders != 0
              ? byReaders
              : _newestFirst(a.publishedAt, b.publishedAt);
        });
    }
    return matching;
  }

  static int _newestFirst(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return b.compareTo(a);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

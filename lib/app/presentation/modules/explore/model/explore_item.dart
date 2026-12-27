import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/explore_item_entity.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';

/// One item as the Explore lists show it.
class ExploreItem {
  final String id;
  final String title;
  final bool isClassic;

  /// The author of a classic, or "Notes by Tania S." for readers' work.
  final String byline;

  /// For readers' work, the first letters of the sharer's name; null for a
  /// classic.
  final String? sharerInitials;

  /// The year a classic was first published.
  final int? year;

  /// Which edition or translation a classic is.
  final String? edition;
  final int? pages;
  final int readers;
  final DateTime? publishedAt;
  final int? currentPage;
  final bool isFinished;
  final Color coverStart;
  final Color coverEnd;

  /// Lower-case text the search box matches against.
  final String searchText;

  const ExploreItem({
    required this.id,
    required this.title,
    required this.isClassic,
    required this.byline,
    required this.sharerInitials,
    required this.year,
    required this.edition,
    required this.pages,
    required this.readers,
    required this.publishedAt,
    required this.currentPage,
    required this.isFinished,
    required this.coverStart,
    required this.coverEnd,
    required this.searchText,
  });

  factory ExploreItem.fromEntity(ExploreItemEntity item) {
    final (start, end) = coverColorsFor(item.title);
    final sharer = item.sharerName ?? 'a reader';
    final kind = item.kind == 'writing' ? 'Writing' : 'Notes';
    // A published book a reader shared names its author; the reader's own
    // notes and writing name the reader.
    final isSharedBook = !item.isClassic && item.kind == 'book';
    final byline = item.isClassic
        ? (item.author ?? '')
        : isSharedBook
            ? '${item.author ?? 'Book'} · shared by $sharer'
            : '$kind by $sharer';
    return ExploreItem(
      id: item.id,
      title: item.title,
      isClassic: item.isClassic,
      byline: byline,
      sharerInitials: item.isClassic ? null : _initials(sharer),
      year: item.firstPublished,
      edition: item.edition,
      pages: item.pageCount,
      readers: item.readerCount,
      publishedAt: item.publishedAt,
      currentPage: item.currentPage,
      isFinished: item.isFinished,
      coverStart: start,
      coverEnd: end,
      searchText: '${item.title} $byline ${item.edition ?? ''}'.toLowerCase(),
    );
  }

  /// Whether the reader has started it and its length is known.
  bool get hasProgress => currentPage != null && pages != null && pages! > 0;

  /// The page to show: never past the last page.
  int get shownPage => hasProgress ? currentPage!.clamp(1, pages!).toInt() : 0;

  double get progress => hasProgress ? shownPage / pages! : 0;

  int get percent => (progress * 100).round();

  static String _initials(String name) {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.map((p) => p[0]).take(2).join().toUpperCase();
  }
}

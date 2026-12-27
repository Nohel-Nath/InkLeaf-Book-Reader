import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/reported_item_entity.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';
import 'package:inkleaf/app/utils/time_ago.dart';

/// One report on an item, as the Reports screen shows it.
class ReportLine {
  final String reason;
  final String? details;
  final String reporter;

  const ReportLine({
    required this.reason,
    required this.details,
    required this.reporter,
  });
}

/// A reported item with all of its open reports, as the Reports screen
/// shows it.
class ReportedItem {
  final String bookId;
  final String title;

  /// What the item is, e.g. "Notes by Tania S." or "Free classic".
  final String byline;
  final int? pages;

  /// How many reports it has, and when the latest one came in.
  final int reportCount;
  final String latestAgo;
  final List<ReportLine> lines;
  final Color coverStart;
  final Color coverEnd;

  const ReportedItem({
    required this.bookId,
    required this.title,
    required this.byline,
    required this.pages,
    required this.reportCount,
    required this.latestAgo,
    required this.lines,
    required this.coverStart,
    required this.coverEnd,
  });

  factory ReportedItem.fromEntity(
    ReportedItemEntity item, {
    required DateTime now,
  }) {
    final (start, end) = coverColorsFor(item.title);
    final sharer = item.sharerName ?? 'a reader';
    final byline = item.isClassic
        ? 'Free classic'
        : '${switch (item.kind) {
            'writing' => 'Writing',
            'notes' => 'Notes',
            _ => 'Book',
          }} by $sharer';
    return ReportedItem(
      bookId: item.bookId,
      title: item.title,
      byline: byline,
      pages: item.pageCount,
      reportCount: item.reports.length,
      latestAgo: timeAgo(item.latestAt, now),
      lines: [
        for (final report in item.reports)
          ReportLine(
            reason: report.reason,
            details: report.details?.trim().isEmpty ?? true
                ? null
                : report.details!.trim(),
            reporter: report.reporterName ?? 'A reader',
          ),
      ],
      coverStart: start,
      coverEnd: end,
    );
  }

  /// The latest reason, used as the reason an item is removed for.
  String get latestReason => lines.first.reason;
}

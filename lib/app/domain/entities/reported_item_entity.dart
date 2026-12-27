/// One reader's report on an item.
class ReportEntryEntity {
  final String reason;
  final String? details;

  /// The reporter's name, or null if their profile has none.
  final String? reporterName;
  final DateTime? createdAt;

  const ReportEntryEntity({
    required this.reason,
    this.details,
    this.reporterName,
    this.createdAt,
  });
}

/// An item in Explore with the open reports on it. Reports of the same item
/// are grouped, newest first.
class ReportedItemEntity {
  final String bookId;
  final String title;

  /// 'book', 'notes' or 'writing'.
  final String kind;
  final bool isClassic;

  /// Who shared it, or null if their profile has no name.
  final String? sharerName;
  final int? pageCount;
  final List<ReportEntryEntity> reports;

  const ReportedItemEntity({
    required this.bookId,
    required this.title,
    required this.kind,
    required this.isClassic,
    required this.reports,
    this.sharerName,
    this.pageCount,
  });

  /// When the latest report came in.
  DateTime? get latestAt => reports.isEmpty ? null : reports.first.createdAt;
}

import 'package:inkleaf/app/domain/entities/free_reason.dart';

/// A classic book added by the admin.
class ClassicBookEntity {
  final String id;
  final String title;
  final String author;
  final int firstPublished;
  final FreeReason freeReason;

  /// Which edition or translation this is, when known.
  final String? edition;
  final int? fileSizeBytes;

  /// Null until the pages have been counted.
  final int? pageCount;

  /// Whether readers can see it in Explore. A book that was only partly
  /// added is not live.
  final bool isLive;

  const ClassicBookEntity({
    required this.id,
    required this.title,
    required this.author,
    required this.firstPublished,
    required this.freeReason,
    this.edition,
    this.fileSizeBytes,
    this.pageCount,
    this.isLive = true,
  });
}

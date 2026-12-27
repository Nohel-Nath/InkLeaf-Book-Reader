import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/book_cover_palette.dart';
import 'package:inkleaf/app/utils/time_ago.dart';

/// One sharing request as the Review requests screen shows it.
class ReviewRequestItem {
  /// The request this was made from, passed on when it is added as a classic.
  final ReviewRequestEntity entity;
  final String bookId;
  final String title;
  final String sharer;
  final String kind;

  /// Null until the pages have been counted.
  final int? pages;
  final String sentAgo;
  final String description;

  /// For a published book ("Other"): its author, edition, publisher and year,
  /// one per line, for the copyright check. Null for notes and writing.
  final String? bookDetails;
  final Color coverStart;
  final Color coverEnd;

  const ReviewRequestItem({
    required this.entity,
    required this.bookId,
    required this.title,
    required this.sharer,
    required this.kind,
    required this.pages,
    required this.sentAgo,
    required this.description,
    required this.coverStart,
    required this.coverEnd,
    this.bookDetails,
  });

  factory ReviewRequestItem.fromEntity(
    ReviewRequestEntity request, {
    required DateTime now,
  }) {
    final (start, end) = coverColorsFor(request.title);
    return ReviewRequestItem(
      entity: request,
      bookId: request.bookId,
      title: request.title,
      sharer: request.sharerName ?? 'a reader',
      kind: switch (request.kind) {
        'writing' => 'Writing',
        'book' => 'Book',
        _ => 'Notes',
      },
      bookDetails: request.kind == 'book' ? _bookDetails(request) : null,
      pages: request.pageCount,
      sentAgo: request.submittedAt == null
          ? 'Sent earlier'
          : timeAgo(request.submittedAt, now),
      description: request.description ?? '',
      coverStart: start,
      coverEnd: end,
    );
  }

  /// A published book ("Other"), which is added as a classic rather than
  /// approved as it is.
  bool get isPublishedBook => entity.kind == 'book';

  static String? _bookDetails(ReviewRequestEntity request) {
    final publication = [
      if (request.publisher != null) request.publisher!,
      if (request.publicationYear != null) '${request.publicationYear}',
    ].join(', ');
    final lines = [
      if (request.author != null) 'Author: ${request.author}',
      if (request.edition != null) 'Edition: ${request.edition}',
      if (publication.isNotEmpty) 'Published: $publication',
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  /// Up to two capital letters from the sharer's name, e.g. "Ayan R." -> "AR".
  String get sharerInitials {
    final parts = sharer.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.map((p) => p[0]).take(2).join().toUpperCase();
  }
}

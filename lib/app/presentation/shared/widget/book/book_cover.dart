import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_cover_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Book cover, as used wherever a book is listed: the book's real cover (the
/// first page of its PDF) when [bookId] is given and the PDF is on the phone,
/// otherwise a generated one (a two-colour gradient with soft circles and the
/// title at the bottom). Height follows the 3 : 4.2 cover ratio of the design.
class BookCover extends StatelessWidget {
  /// The book, to look up its real cover. Without it the generated cover is
  /// always shown.
  final String? bookId;
  final String title;
  final Color colorStart;
  final Color colorEnd;
  final double width;

  /// Title size. Defaults to a size that grows with [width].
  final double? fontSize;

  /// Drawn over the whole cover, e.g. the "Preparing" veil.
  final Widget? overlay;

  const BookCover({
    required this.title,
    required this.colorStart,
    required this.colorEnd,
    required this.width,
    this.fontSize,
    this.overlay,
    this.bookId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final small = width < 56;
    final height = width * 4.2 / 3;
    final padding = small ? 5.0 : 9.0;
    final radius = small
        ? const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(8),
            bottomRight: Radius.circular(8),
            bottomLeft: Radius.circular(4),
          )
        : const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(12),
            bottomRight: Radius.circular(12),
            bottomLeft: Radius.circular(6),
          );

    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colorStart,
              offset: const Offset(0, 10),
              blurRadius: 20,
              spreadRadius: -12,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned.fill(
                child: _CoverArt(
                  bookId: bookId,
                  generated: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            // 150deg in CSS terms.
                            gradient: LinearGradient(
                              begin: const Alignment(-0.5, -0.866),
                              end: const Alignment(0.5, 0.866),
                              colors: [colorStart, colorEnd],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -width * 0.28,
                        top: -height * 0.18,
                        width: width * 0.8,
                        height: width * 0.8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                      Positioned(
                        left: width * 0.12,
                        top: height * 0.22,
                        width: width * 0.45,
                        height: width * 0.45,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.all(padding),
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              title,
                              maxLines: 4,
                              overflow: TextOverflow.clip,
                              style: coverTitle.copyWith(
                                fontSize: fontSize ?? math.max(6, width / 7.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Spine shading on the left edge.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 5,
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.12)),
              ),
              if (overlay != null) Positioned.fill(child: overlay!),
            ],
          ),
        ),
      ),
    );
  }
}

/// The art of a cover: the book's real cover image when there is one, else
/// [generated]. Both fill the cover.
class _CoverArt extends StatefulWidget {
  final String? bookId;
  final Widget generated;

  const _CoverArt({required this.bookId, required this.generated});

  @override
  State<_CoverArt> createState() => _CoverArtState();
}

class _CoverArtState extends State<_CoverArt> {
  /// The cover file found, with the book it belongs to. Kept with its id so a
  /// card reused for another book never shows the old book's cover.
  final MutableState<({String id, File file})?> _image =
      MutableState<({String id, File file})?>(initialValue: null);

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void dispose() {
    _image.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_CoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A card with no cover for its book yet looks again: the book may have
    // been downloaded since the card was first built.
    if (_image.value?.id != widget.bookId) _find();
  }

  Future<void> _find() async {
    final id = widget.bookId;
    if (id == null || !getIt.isRegistered<BookCoverService>()) return;
    final file = await getIt<BookCoverService>().coverFor(id);
    if (mounted && file != null && id == widget.bookId) {
      _image.value = (id: id, file: file);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StateBuilder<({String id, File file})?>(
      state: _image,
      builder: (context, found, _) {
        if (found == null || found.id != widget.bookId) return widget.generated;
        return Image.file(
          found.file,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, error, stackTrace) => widget.generated,
        );
      },
    );
  }
}

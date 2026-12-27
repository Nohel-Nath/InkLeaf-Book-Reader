import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/mark_description.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// One mark in the Marks and notes list: a strip in the mark's colour, what
/// kind of mark it is, and the reader's words or a short description.
/// Tapping it goes to its page.
class MarkCard extends StatelessWidget {
  final AnnotationEntity mark;
  final VoidCallback? onTap;

  const MarkCard({required this.mark, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    // A sticky note is always yellow on the page, whatever ink was chosen.
    final swatch = mark.type == AnnotationType.note
        ? stickyNote
        : Color(0xFF000000 | mark.color);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        label: '${mark.kindLabel} on page ${mark.page}',
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: shadowTint.withValues(alpha: 0.2),
                offset: const Offset(0, 4),
                blurRadius: 14,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Material(
            color: surfaceWhite,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 5,
                        decoration: BoxDecoration(
                          color: swatch,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(mark.kindLabel, style: _markKind),
                            const SizedBox(height: 4),
                            Text(
                              mark.preview,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  mark.hasText ? _markText : _markDescription,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const TextStyle _markKind = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: inkSecondary,
);

const TextStyle _markText = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 14.5,
  height: 1.4,
  fontWeight: FontWeight.w400,
  color: inkPrimary,
);

const TextStyle _markDescription = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 14,
  height: 1.4,
  fontWeight: FontWeight.w400,
  color: inkSecondary,
);

import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/privacy/model/privacy_section.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A white card for one topic: a tinted icon tile and the heading, then the
/// paragraphs. It matches the cards on the Profile page.
class PrivacySectionCard extends StatelessWidget {
  final PrivacySection section;

  const PrivacySectionCard({required this.section, super.key});

  static const double _tileSize = 38;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: dimen_14),
      padding: const EdgeInsets.all(dimen_16),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_22),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: _tileSize,
                height: _tileSize,
                decoration: BoxDecoration(
                  color: brandSoft,
                  borderRadius: BorderRadius.circular(dimen_12),
                ),
                child: Center(
                  child: StrokeIcon(
                    section.icon,
                    size: 18,
                    color: brandPrimary,
                  ),
                ),
              ),
              const SizedBox(width: dimen_14),
              Expanded(child: Text(section.title, style: cardTitle)),
            ],
          ),
          for (final paragraph in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(top: dimen_10),
              child: Text(paragraph, style: sheetLead),
            ),
        ],
      ),
    );
  }
}

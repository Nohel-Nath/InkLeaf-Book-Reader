import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/book_text_search.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// One search result: the page number and a snippet of the page with the
/// matched text highlighted.
class SearchResultTile extends StatelessWidget {
  final SearchHit hit;
  final VoidCallback? onTap;

  const SearchResultTile({required this.hit, this.onTap, super.key});

  static final TextStyle _pageLabel = fieldHint.copyWith(
    color: brandPrimary,
    fontWeight: FontWeight.w600,
  );

  static final TextStyle _snippet = noteText.copyWith(
    fontSize: 13.5,
    height: 1.4,
    color: inkPrimary,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_10),
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_16),
        child: InkWell(
          borderRadius: BorderRadius.circular(dimen_16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(dimen_14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Page ${hit.page}', style: _pageLabel),
                const SizedBox(height: dimen_4),
                Text.rich(
                  TextSpan(
                    style: _snippet,
                    children: [
                      TextSpan(text: hit.before),
                      TextSpan(
                        text: hit.match,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          backgroundColor: brandSoft,
                        ),
                      ),
                      TextSpan(text: hit.after),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

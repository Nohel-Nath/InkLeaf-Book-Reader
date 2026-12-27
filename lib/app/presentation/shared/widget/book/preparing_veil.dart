import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/arc_spinner.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Dark veil with a spinner and "Preparing", drawn over the cover of a book
/// that is still being processed.
class PreparingVeil extends StatelessWidget {
  const PreparingVeil({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: processingScrim,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ArcSpinner(
            size: 22,
            strokeWidth: 2.5,
            trackColor: Color(0x59FFFFFF),
            arcColor: surfaceWhite,
          ),
          SizedBox(height: dimen_8),
          Text('Preparing', style: processingLabel),
        ],
      ),
    );
  }
}

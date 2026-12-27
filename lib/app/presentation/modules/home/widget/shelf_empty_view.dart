import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Shown on Home when the reader has not uploaded a book yet.
class ShelfEmptyView extends StatelessWidget {
  final VoidCallback? onBrowseExplore;

  const ShelfEmptyView({this.onBrowseExplore, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: dimen_12, vertical: 20),
      child: Column(
        children: [
          // Books on a little shelf that bob, with sparkles; the plain leaning
          // books are the fallback.
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: SizedBox(
              width: 190,
              height: 150,
              child: AppLottie(
                AppLottieAsset.shelf,
                fallback: Center(child: _EmptyArt()),
              ),
            ),
          ),
          const Text(
            'Your shelf is empty',
            textAlign: TextAlign.center,
            style: dialogTitle,
          ),
          const SizedBox(height: dimen_8),
          const Text(
            'Upload a PDF and it will show up here. You can also '
            'read free classics in Explore.',
            textAlign: TextAlign.center,
            style: authLead,
          ),
          const SizedBox(height: 20),
          SoftButton(
            label: 'Browse Explore',
            icon: StrokeIcons.globe,
            onPressed: onBrowseExplore,
          ),
        ],
      ),
    );
  }
}

/// Three empty-shelf books leaning together.
class _EmptyArt extends StatelessWidget {
  const _EmptyArt();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 150,
      height: 120,
      child: Stack(
        children: [
          _ArtBook(
            left: 20,
            width: 46,
            height: 88,
            turns: -10,
            color: dropBorder,
          ),
          _ArtBook(
            left: 52,
            width: 50,
            height: 110,
            gradient: brandCardGradient,
          ),
          _ArtBook(
            left: 96,
            width: 40,
            height: 80,
            turns: 10,
            color: shelfYellow,
          ),
        ],
      ),
    );
  }
}

class _ArtBook extends StatelessWidget {
  final double left;
  final double width;
  final double height;

  /// Tilt in degrees, clockwise.
  final double turns;
  final Color? color;
  final Gradient? gradient;

  const _ArtBook({
    required this.left,
    required this.width,
    required this.height,
    this.turns = 0,
    this.color,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      bottom: 0,
      child: Transform.rotate(
        angle: turns * 3.1415926535 / 180,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            gradient: gradient,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(12),
              bottomRight: Radius.circular(12),
              bottomLeft: Radius.circular(8),
            ),
          ),
        ),
      ),
    );
  }
}

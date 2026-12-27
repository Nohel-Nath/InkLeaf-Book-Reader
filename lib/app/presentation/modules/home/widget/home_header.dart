import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The top of Home: a greeting with the reader's avatar, and the gradient
/// card that invites them to upload a book.
class HomeHeader extends StatelessWidget {
  final String greeting;
  final String name;
  final String initials;

  /// The reader's profile image. Their initials show when there is none.
  final ImageProvider? avatar;
  final VoidCallback? onProfileTapped;
  final VoidCallback? onUploadTapped;

  const HomeHeader({
    required this.greeting,
    required this.name,
    required this.initials,
    this.avatar,
    this.onProfileTapped,
    this.onUploadTapped,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: dimen_4),
          child: Row(
            children: [
              _Avatar(
                initials: initials,
                image: avatar,
                onTap: onProfileTapped,
              ),
              const SizedBox(width: dimen_12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting, style: helloGreeting),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: helloName,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 26),
          child: _UploadHero(onTap: onUploadTapped),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final String initials;
  final ImageProvider? image;
  final VoidCallback? onTap;

  const _Avatar({required this.initials, this.image, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Profile',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: brandCardGradient,
            boxShadow: [
              const BoxShadow(color: surfaceWhite, spreadRadius: 3),
              BoxShadow(
                color: brandShadowTint.withValues(alpha: 0.6),
                offset: const Offset(0, 6),
                blurRadius: 14,
                spreadRadius: -6,
              ),
            ],
          ),
          child: image == null
              ? Text(initials, style: avatarSmallInitials)
              : ClipOval(
                  child: Image(
                    image: image!,
                    width: 46,
                    height: 46,
                    fit: BoxFit.cover,
                    // If the picture cannot be loaded, fall back to initials.
                    errorBuilder: (context, error, stackTrace) =>
                        Text(initials, style: avatarSmallInitials),
                  ),
                ),
        ),
      ),
    );
  }
}

class _UploadHero extends StatelessWidget {
  final VoidCallback? onTap;

  const _UploadHero({this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: brandShadowTint.withValues(alpha: 0.85),
            offset: const Offset(0, 20),
            blurRadius: 34,
            spreadRadius: -18,
          ),
        ],
      ),
      child: Material(
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(gradient: brandCardGradient),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                // Three books breathing, with an upload arrow rising above
                // them; the still stack is the fallback.
                const Positioned(
                  right: 2,
                  bottom: 0,
                  width: 124,
                  height: 140,
                  child: AppLottie(
                    AppLottieAsset.hero,
                    fallback: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: EdgeInsets.only(right: 12, bottom: 14),
                        child: _BookStack(),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: constraints.maxWidth * 0.6,
                            child: const Text(
                              'Add a new book to your shelf',
                              style: heroTitle,
                            ),
                          ),
                          const SizedBox(height: dimen_4),
                          const Text(
                            'PDF only, up to 50 MB',
                            maxLines: 1,
                            softWrap: false,
                            style: heroSubtitle,
                          ),
                          const SizedBox(height: dimen_16),
                          const _UploadPill(),
                        ],
                      );
                    },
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

class _UploadPill extends StatelessWidget {
  const _UploadPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: dimen_40,
      padding: const EdgeInsets.symmetric(horizontal: dimen_16),
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StrokeIcon(StrokeIcons.upload, size: 17, color: brandPrimary),
          const SizedBox(width: dimen_8),
          Text(
            'Upload a book',
            style: smallButtonLabel.copyWith(color: brandPrimary),
          ),
        ],
      ),
    );
  }
}

/// Three little books standing together, in the corner of the hero card.
class _BookStack extends StatelessWidget {
  const _BookStack();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 104,
      height: 110,
      child: Stack(
        children: [
          _Spine(left: 6, height: 84, color: shelfYellow, turns: -8),
          _Spine(left: 36, height: 100, color: surfaceWhite, hasLines: true),
          _Spine(left: 66, height: 76, color: shelfMint, turns: 9),
        ],
      ),
    );
  }
}

class _Spine extends StatelessWidget {
  final double left;
  final double height;
  final Color color;

  /// Tilt in degrees, clockwise.
  final double turns;
  final bool hasLines;

  const _Spine({
    required this.left,
    required this.height,
    required this.color,
    this.turns = 0,
    this.hasLines = false,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      bottom: 0,
      child: Transform.rotate(
        angle: turns * 3.1415926535 / 180,
        child: Container(
          width: 30,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(5),
              topRight: Radius.circular(7),
              bottomRight: Radius.circular(7),
              bottomLeft: Radius.circular(5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                offset: const Offset(0, 6),
                blurRadius: 12,
                spreadRadius: -6,
              ),
            ],
          ),
          child: hasLines
              ? const Stack(
                  children: [
                    _Line(top: 14, color: dropBorder),
                    _Line(top: 21, color: dropBorder),
                    _Line(top: 28, color: shelfLavender),
                  ],
                )
              : null,
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final double top;
  final Color color;

  const _Line({required this.top, required this.color});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 7,
      right: 7,
      top: top,
      height: 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

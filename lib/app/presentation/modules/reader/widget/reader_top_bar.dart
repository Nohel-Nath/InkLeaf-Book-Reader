import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/reader_circle_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_back_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_icon_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/motion.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Top bar of the Reader: back, the book title with the current section
/// under it, then Search and Bookmark.
class ReaderTopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isBookmarked;
  final VoidCallback? onBack;
  final VoidCallback? onSearch;
  final VoidCallback? onVoice;
  final VoidCallback? onBookmark;

  const ReaderTopBar({
    required this.title,
    required this.subtitle,
    required this.isBookmarked,
    this.onBack,
    this.onSearch,
    this.onVoice,
    this.onBookmark,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          CircleBackButton(onPressed: onBack),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: readerTitle,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: readerSubtitle,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          CircleIconButton(
            icon: StrokeIcons.search,
            semanticLabel: 'Search in book',
            onPressed: onSearch,
          ),
          const SizedBox(width: 8),
          ReaderCircleButton(
            semanticLabel: 'Record a voice note for this page',
            onPressed: onVoice,
            child: const SvgIcon(SvgIcons.mic, size: 19, color: inkPrimary),
          ),
          const SizedBox(width: 8),
          _BookmarkButton(isBookmarked: isBookmarked, onPressed: onBookmark),
        ],
      ),
    );
  }
}

/// The bookmark button. When a page gets bookmarked the icon pops and a small
/// burst of sparks plays around it, once. With "remove animations" on, only
/// the icon changes.
class _BookmarkButton extends StatefulWidget {
  final bool isBookmarked;
  final VoidCallback? onPressed;

  const _BookmarkButton({required this.isBookmarked, this.onPressed});

  @override
  State<_BookmarkButton> createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State<_BookmarkButton> {
  final MutableState<bool> _burst = MutableState<bool>(initialValue: false);

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_BookmarkButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isBookmarked &&
        widget.isBookmarked &&
        !reduceMotionOf(context)) {
      _burst.value = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final marked = widget.isBookmarked;
    final icon = SvgIcon(
      SvgIcons.bookmark,
      size: 19,
      color: marked ? bookmarkInk : inkPrimary,
      fillColor: marked ? bookmarkFill : null,
    );
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        ReaderCircleButton(
          semanticLabel: 'Bookmark this page',
          onPressed: widget.onPressed,
          child: marked && !reduceMotionOf(context)
              ? TweenAnimationBuilder<double>(
                  key: const ValueKey('marked'),
                  tween: Tween<double>(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 450),
                  curve: easeSpring,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: icon,
                )
              : icon,
        ),
        StateBuilder<bool>(
          state: _burst,
          builder: (context, burst, _) => burst
              ? Positioned(
                  left: -30,
                  top: -30,
                  width: 100,
                  height: 100,
                  child: AppLottie(
                    AppLottieAsset.burst,
                    onFinished: () {
                      if (mounted) _burst.value = false;
                    },
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

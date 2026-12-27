import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// Gradient card at the top of the profile: avatar (the user's image, or their
/// initials), the main line (their name, or their email until they have one)
/// and, when there is a name, the email underneath.
class ProfileCard extends StatelessWidget {
  final String initials;
  final String title;
  final String? subtitle;

  /// The user's profile image. Null shows [initials] instead.
  final ImageProvider? avatarImage;

  const ProfileCard({
    required this.initials,
    required this.title,
    this.subtitle,
    this.avatarImage,
    super.key,
  });

  static const double _avatarSize = 68;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: dimen_4, bottom: dimen_24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: brandCardGradient,
        borderRadius: BorderRadius.circular(dimen_28),
        boxShadow: [
          BoxShadow(
            color: brandShadowTint.withValues(alpha: 0.85),
            offset: const Offset(0, 18),
            blurRadius: 30,
            spreadRadius: -16,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft decorative circle peeking out of the top-right corner.
          Positioned(
            right: -50,
            top: -60,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: surfaceWhite.withValues(alpha: 0.14),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              dimen_20,
              dimen_24,
              dimen_20,
              dimen_22,
            ),
            child: Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: dimen_16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: profileName,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: profileEmail,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final initialsText = Text(initials, style: avatarInitials);
    final image = avatarImage;

    return Container(
      width: _avatarSize,
      height: _avatarSize,
      decoration: const BoxDecoration(
        color: surfaceWhite,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: image == null
          ? initialsText
          : ClipOval(
              child: Image(
                image: image,
                width: _avatarSize,
                height: _avatarSize,
                fit: BoxFit.cover,
                // Initials until the picture is ready, and if it cannot load.
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (frame == null && !wasSynchronouslyLoaded) {
                    return Center(child: initialsText);
                  }
                  return child;
                },
                errorBuilder: (context, error, stackTrace) =>
                    Center(child: initialsText),
              ),
            ),
    );
  }
}

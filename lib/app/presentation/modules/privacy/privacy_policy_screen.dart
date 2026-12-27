import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/core/constants/app_constants.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/privacy/model/privacy_section.dart';
import 'package:inkleaf/app/presentation/modules/privacy/widget/privacy_section_card.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// How InkLeaf handles a reader's data: a short summary on top, then one card
/// for each topic.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends ScreenState<PrivacyPolicyScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenAppBar(
              title: 'Privacy Policy',
              subtitle: 'Last updated ${AppConstants.privacyUpdated}',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  dimen_18,
                  dimen_4,
                  dimen_18,
                  dimen_24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const _Summary(),
                  for (final section in privacySections)
                    PrivacySectionCard(section: section),
                  if (AppConstants.supportEmail.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: dimen_4),
                      child: Text(
                        'Questions about your privacy? Write to '
                        '${AppConstants.supportEmail}.',
                        textAlign: TextAlign.center,
                        style: footHint,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The short version, in a gradient card like the one on the Profile page.
class _Summary extends StatelessWidget {
  const _Summary();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: dimen_20),
      padding: const EdgeInsets.all(dimen_18),
      decoration: BoxDecoration(
        gradient: brandCardGradient,
        borderRadius: BorderRadius.circular(dimen_22),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StrokeIcon(StrokeIcons.shield, size: 26, color: surfaceWhite),
          SizedBox(width: dimen_14),
          Expanded(
            child: Text(
              'Your books are yours. They stay private unless you choose to '
              'share them, and you can delete your account and everything in '
              'it at any time.',
              style: TextStyle(
                fontFamily: fontFamilyOutfit,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.45,
                color: surfaceWhite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

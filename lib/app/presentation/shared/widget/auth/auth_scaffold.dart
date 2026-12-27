import 'package:flutter/material.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_background.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_back_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';

/// Page frame shared by the sign-in screens: misty background, an optional
/// round back button and a scrolling column with 24px side padding.
class AuthScaffold extends StatelessWidget {
  final VoidCallback? onBack;
  final List<Widget> children;

  const AuthScaffold({
    required this.children,
    this.onBack,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final hasBack = onBack != null;
    return Scaffold(
      backgroundColor: screenBackground,
      body: AuthBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasBack)
                SizedBox(
                  height: dimen_56,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      dimen_18,
                      5,
                      dimen_18,
                      dimen_0,
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: RiseIn(
                        distance: -10,
                        child: CircleBackButton(onPressed: onBack),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    dimen_24,
                    hasBack ? dimen_0 : dimen_10,
                    dimen_24,
                    dimen_24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < children.length; i++)
                        RiseIn(index: i, child: children[i]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

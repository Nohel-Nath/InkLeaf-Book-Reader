import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/shared/widget/app_background.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';

class ScreenBuilder<T> extends GoRoute {
  final Widget Function(BuildContext, GoRouterState) screenBuilder;

  ScreenBuilder({
    required super.path,
    required super.name,
    required this.screenBuilder,
    super.parentNavigatorKey,
    super.routes,
    super.onExit,
    super.redirect,

    /// Rises the whole screen in when it first opens. Screens that stagger
    /// their own parts, or that have their own timeline (splash, the sign-in
    /// forms, the success screens, the tabs, the reader), turn this off.
    bool entrance = true,

    /// Like [entrance], for a screen that slides in: the content starts at
    /// once and is already partly visible on the first frame, so the screen
    /// never arrives blank and then blinks into view.
    bool smoothEntrance = false,
  }) : super(
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage(
              name: name,
              key: state.pageKey,
              child: AppBackground(
                child: smoothEntrance
                    ? RiseIn(
                        distance: 18,
                        immediate: true,
                        startOpacity: 0.6,
                        child: screenBuilder.call(context, state),
                      )
                    : entrance
                        ? RiseIn(
                            distance: 18,
                            child: screenBuilder.call(context, state),
                          )
                        : screenBuilder.call(context, state),
              ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                const begin = Offset(1.0, 0.0);
                const end = Offset.zero;
                const curve = Curves.ease;

                final tween = Tween(begin: begin, end: end)
                    .chain(CurveTween(curve: curve));

                return SlideTransition(
                  position: animation.drive(tween),
                  child: child,
                );
              },
            );
          },
        );
}

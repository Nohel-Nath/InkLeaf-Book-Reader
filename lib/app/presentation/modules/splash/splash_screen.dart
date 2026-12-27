import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/splash/view_model/splash_view_model.dart';
import 'package:inkleaf/app/presentation/modules/splash/widget/splash_background.dart';
import 'package:inkleaf/app/presentation/modules/splash/widget/splash_logo.dart';
import 'package:inkleaf/app/presentation/modules/splash/widget/splash_particles.dart';
import 'package:inkleaf/app/presentation/modules/splash/widget/splash_progress_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/fade_up.dart';
import 'package:inkleaf/app/presentation/shared/widget/timeline_builder.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/routes/open_with_handler.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ScreenState<SplashScreen> {
  /// The loading bar finishes filling at 3.3s, then the app moves on.
  static const Duration _showFor = Duration(milliseconds: 3400);

  late final SplashViewModel vm = factoryViewModel(SplashViewModel.new);

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Works out where to go while the animation plays, then waits for the
  /// animation to finish before moving on.
  Future<void> _start() async {
    final results = await Future.wait<String?>([
      _resolveRouteName(),
      Future<String?>.delayed(_showFor),
    ]);
    if (!mounted) return;
    context.goNamed(results[0]!);
    OpenWithHandler.markReady();
  }

  Future<String> _resolveRouteName() async {
    try {
      return await vm.resolveStartRouteName();
    } catch (_) {
      return AppRoutes.login.name;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          const SplashBackground(),
          TimelineBuilder(
            builder: (context, seconds) {
              return Stack(
                children: [
                  SplashParticles(seconds: seconds),
                  Align(
                    alignment: Alignment.center,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SplashLogo(seconds: seconds),
                          const SizedBox(height: 34),
                          FadeUp(
                            seconds: seconds,
                            delay: 1.3,
                            duration: 0.7,
                            child: const Text(
                              'InkLeaf',
                              textAlign: TextAlign.center,
                              style: splashTitle,
                            ),
                          ),
                          const SizedBox(height: dimen_8),
                          FadeUp(
                            seconds: seconds,
                            delay: 1.5,
                            duration: 0.7,
                            child: const Text(
                              'Read it. Mark it. Ask about it.',
                              textAlign: TextAlign.center,
                              style: splashTagline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 92 + bottomInset,
                    child: Center(child: SplashProgressBar(seconds: seconds)),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

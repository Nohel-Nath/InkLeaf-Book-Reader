import 'package:flutter/material.dart';

/// Easing and timing shared by the entrance and pop animations.
const Curve easeOutSoft = Cubic(0.2, 0.85, 0.25, 1);
const Curve easeSpring = Cubic(0.22, 1.25, 0.36, 1);

const Duration entranceDuration = Duration(milliseconds: 600);
const Duration entranceStep = Duration(milliseconds: 42);

/// Whether the phone asks for no animation (the system "remove animations"
/// or "reduce motion" setting). Every decorative motion checks this.
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

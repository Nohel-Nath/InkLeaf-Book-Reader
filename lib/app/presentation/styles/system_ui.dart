import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Status bar for screens with a light background: fully transparent so the
/// page background shows through, with dark icons.
///
/// Android reads [SystemUiOverlayStyle.statusBarIconBrightness]; iOS reads
/// [SystemUiOverlayStyle.statusBarBrightness], which describes the app content
/// behind the bar, so the two values are opposite.
const SystemUiOverlayStyle lightScreenOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemStatusBarContrastEnforced: false,
);

/// Status bar for screens with a dark background: fully transparent with
/// light icons.
const SystemUiOverlayStyle darkScreenOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemStatusBarContrastEnforced: false,
);

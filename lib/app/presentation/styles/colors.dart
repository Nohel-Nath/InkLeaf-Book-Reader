import 'package:flutter/material.dart';

const Color primaryColor = Color(0xFF66FFB6);
const Color backgroundColor = Colors.white;
const Color fontColorBlack = Colors.black;
const Color fontColorWhite = Colors.white;
const Color fontColorDarGrey = Color(0xFF676767);
const Color fontColorLightGrey = Color(0xFFD8D8D8);

// InkLeaf brand palette.
const Color brandPrimary = Color(0xFF24708A);
const Color brandAccent = Color(0xFF3BB59A);
const Color brandIndigo = Color(0xFF2E3B88);
const Color brandSoft = Color(0xFFE1F1F0);
const Color brandGradientStart = Color(0xFF4FCFA8);
const Color brandGradientMiddle = Color(0xFF2C8E98);
const Color brandGradientEnd = Color(0xFF2E3B88);

const Color screenBackground = Color(0xFFEEF4F5);
const Color surfaceWhite = Color(0xFFFFFFFF);
const Color authGlowMint = Color(0xFFCDE9E3);
const Color authGlowBlue = Color(0xFFD6E2F5);

const Color dangerColor = Color(0xFFE5484D);
const Color dangerSoft = Color(0xFFFFE9EA);
const Color segmentTrack = Color(0xFFEAF2F3);

const Color inkPrimary = Color(0xFF132A35);
const Color inkSecondary = Color(0xFF56707A);
const Color inkTertiary = Color(0xFF97ABB2);

const Color shadowTint = Color(0xFF1C485C);
const Color brandShadowTint = Color(0xFF24708A);

const Color splashTop = Color(0xFF4E6D7A);
const Color splashMiddle = Color(0xFF7695A0);
const Color splashBottom = Color(0xFFA9C0C6);
const Color splashGlow = Color(0xFFBEE1E4);
const Color splashHalo = Color(0xFF8CF5D7);
const Color splashTitleColor = Color(0xFF10222B);
const Color splashTaglineColor = Color(0xFF1F3A46);

/// 145deg brand gradient used by the app icon and success badge.
const LinearGradient brandGradient = LinearGradient(
  begin: Alignment(-0.574, -0.819),
  end: Alignment(0.574, 0.819),
  colors: [brandGradientStart, brandGradientMiddle, brandGradientEnd],
  stops: [0, 0.46, 1],
);

/// 140deg gradient on the large cards (the profile card, the upload card).
const LinearGradient brandCardGradient = LinearGradient(
  begin: Alignment(-0.643, -0.766),
  end: Alignment(0.643, 0.766),
  colors: [Color(0xFF3FBF9E), Color(0xFF2A7E92), Color(0xFF2E3B88)],
  stops: [0, 0.48, 1],
);

// Admin panel surfaces and tints.
const Color softSurface = Color(0xFFF5FAFA);
const Color lineColor = Color(0xFFDCE8EA);
const Color grabHandle = Color(0xFFD3E2E5);
const Color dropBorder = Color(0xFFBFDCE0);
const Color successInk = Color(0xFF0F8A6A);

// The grey badge on the "Account deleted" screen.
const Color neutralGradientStart = Color(0xFFB4C0C5);
const Color neutralGradientMiddle = Color(0xFF8C9CA3);
const Color neutralGradientEnd = Color(0xFF6B7B83);
const Color warnSoft = Color(0xFFFFF4DA);
const Color warnInk = Color(0xFF7A4B00);
const Color scrimColor = Color(0x6B132A35);

// Home, Add a book and Uploading.
const Color neutralBadgeSoft = Color(0xFFEAF2F3);
const Color successSoft = Color(0xFFE3F7F0);
const Color reviewInk = Color(0xFF9A5B00);
const Color reviewSoft = Color(0xFFFFF1D1);
const Color progressTrack = Color(0xFFE1ECEE);
const Color ringTrack = Color(0xFFDDEBEC);
const Color spinnerTrack = Color(0xFFBFE3DA);
const Color tipInk = Color(0xFF1D5C72);
const Color processingScrim = Color(0x8C132A35);
const Color shelfYellow = Color(0xFFFFE07A);
const Color shelfMint = Color(0xFF9FE3D0);
const Color shelfLavender = Color(0xFFE4E0FA);

/// Ends of the gradient on the upload progress ring.
const Color ringStart = Color(0xFF2E3B88);
const Color ringEnd = Color(0xFF3FBF9E);

// Reader.
const Color readerBackground = Color(0xFFE7EDEE);
const Color paperColor = Color(0xFFFFFDF8);
const Color paperInk = Color(0xFF2A2620);
const Color paperMuted = Color(0xFFA39E92);
const Color bookmarkInk = Color(0xFFB7791F);
const Color bookmarkFill = Color(0xFFFFE07A);
const Color markerYellow = Color(0xE6FFE07A);
const Color markerGreen = Color(0xBF96E6B4);
const Color selectionTint = Color(0x383BB59A);
const Color stickyNote = Color(0xFFFFE58A);
const Color stickyNoteInk = Color(0xFF7A5B00);
const Color snackbarAction = Color(0xFF8FE3CC);
const Color navButtonFill = Color(0xFFEAF3F3);
const Color hintScrim = Color(0xD9132A35);
const Color waveformRest = Color(0xFFC8DCE0);

/// The four highlighter colours in the text-selection menu.
const List<Color> highlightPalette = [
  Color(0xFFFFE07A),
  Color(0xFF96E6B4),
  Color(0xFFFFA8C5),
  Color(0xFFA5C8FF),
];

/// The six ink colours for drawing.
const List<Color> inkPalette = [
  Color(0xFFE5484D),
  Color(0xFFFFD43B),
  Color(0xFF40C057),
  Color(0xFFF06595),
  Color(0xFF4C6EF5),
  Color(0xFF1E1B3A),
];

// Soft page glows: teal at the top right, indigo at the top left.
const Color screenGlowTeal = Color(0x333BB59A);
const Color screenGlowIndigo = Color(0x212E3B88);

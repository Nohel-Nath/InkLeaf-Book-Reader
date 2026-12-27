import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_record_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/waveform_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The sheet for recording a voice note: tap the mic, talk (up to five
/// minutes), stop, listen back, give it a name if you like, and save.
/// It closes with the [VoiceRecordingResult], or null if it was dismissed.
class VoiceRecordSheet extends StatefulWidget {
  /// The page the note is for.
  final int page;

  /// The sentence the note is attached to, or null for a note on the page.
  final String? quote;

  /// The label of the final button ("Save", or "Place on page").
  final String primaryLabel;

  const VoiceRecordSheet({
    required this.page,
    required this.primaryLabel,
    this.quote,
    super.key,
  });

  static Future<VoiceRecordingResult?> show(
    BuildContext context, {
    required int page,
    required String primaryLabel,
    String? quote,
  }) {
    return showModalBottomSheet<VoiceRecordingResult>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: scrimColor,
      builder: (_) => VoiceRecordSheet(
        page: page,
        quote: quote,
        primaryLabel: primaryLabel,
      ),
    );
  }

  @override
  State<VoiceRecordSheet> createState() => _VoiceRecordSheetState();
}

class _VoiceRecordSheetState extends BaseState<VoiceRecordSheet> {
  late final VoiceRecordViewModel vm = factoryViewModel(
    VoiceRecordViewModel.new,
  );

  void _finish() {
    final result = vm.takeResult();
    if (result != null) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: surfaceWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: grabHandle,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Text(
                  'Voice note for page ${widget.page}',
                  style: dialogTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  widget.quote == null
                      ? 'Saved on this page, only you can hear it'
                      : 'Attached to the line you selected',
                  style: _subtitle,
                ),
                if (widget.quote != null) _Quote(text: widget.quote!),
                StateBuilder<VoiceRecordStage>(
                  state: vm.stage,
                  builder: (context, stage, _) => switch (stage) {
                    VoiceRecordStage.idle => _buildIdle(),
                    VoiceRecordStage.recording => _buildRecording(),
                    VoiceRecordStage.review => _buildReview(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdle() {
    return Column(
      children: [
        const SizedBox(height: 10),
        const Text('0:00', style: _bigTime),
        const SizedBox(height: 2),
        const Text(
          'Tap the mic to start. Up to 5 minutes.',
          style: _hint,
        ),
        const SizedBox(height: 12),
        const _LiveBars(levels: [], isLive: false),
        const SizedBox(height: 6),
        _RecordButton(onTap: vm.start, isStop: false),
        MultiStateBuilder(
          states: [vm.message, vm.needsSettings],
          builder: (context, _, __) {
            final text = vm.message.value;
            if (text == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                children: [
                  Text(text, textAlign: TextAlign.center, style: _problem),
                  if (vm.needsSettings.value)
                    TextButton(
                      onPressed: vm.openSettings,
                      child: const Text('Open settings'),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecording() {
    return Column(
      children: [
        const SizedBox(height: 10),
        StateBuilder<int>(
          state: vm.seconds,
          builder: (context, seconds, _) => Text(_clock(seconds),
              style: _bigTime.copyWith(color: dangerColor),),
        ),
        const SizedBox(height: 2),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.circle, size: 8, color: dangerColor),
            SizedBox(width: 6),
            Text('Recording', style: _hint),
          ],
        ),
        const SizedBox(height: 12),
        StateBuilder<List<double>>(
          state: vm.liveLevels,
          builder: (context, levels, _) =>
              _LiveBars(levels: levels, isLive: true),
        ),
        const SizedBox(height: 6),
        _RecordButton(onTap: vm.stop, isStop: true),
      ],
    );
  }

  Widget _buildReview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceWhite,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: shadowTint.withValues(alpha: 0.2),
                offset: const Offset(0, 4),
                blurRadius: 14,
                spreadRadius: -6,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: MultiStateBuilder(
              states: [
                vm.playback.currentId,
                vm.playback.isPlaying,
                vm.playback.position,
              ],
              builder: (context, _, __) {
                final isCurrent =
                    vm.playback.currentId.value == VoiceRecordViewModel.draftId;
                final total = vm.durationMs;
                final progress = isCurrent && total > 0
                    ? vm.playback.position.value.inMilliseconds / total
                    : 0.0;
                return Row(
                  children: [
                    _PlayDot(
                      isPlaying: isCurrent && vm.playback.isPlaying.value,
                      onTap: vm.togglePreview,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: WaveformBar(
                        levels: vm.waveform,
                        progress: progress,
                        onSeek: vm.seekPreview,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _clock((total / 1000).round()),
                      style: _duration,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        AuthTextField(
          label: 'Label (optional)',
          placeholder: 'e.g. My explanation of elasticity',
          icon: StrokeIcons.edit,
          controller: vm.label,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SoftButton(
                label: 'Record again',
                isWhite: true,
                onPressed: vm.recordAgain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AuthButton(
                label: widget.primaryLabel,
                onPressed: _finish,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _clock(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class _Quote extends StatelessWidget {
  final String text;

  const _Quote({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF5FAFA),
        border: Border(left: BorderSide(color: ringEnd, width: 3)),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(12)),
      ),
      child: Text(
        '"$text"',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: _quote,
      ),
    );
  }
}

/// The bars that dance while recording, or sit flat before it starts.
class _LiveBars extends StatelessWidget {
  final List<double> levels;
  final bool isLive;

  const _LiveBars({required this.levels, required this.isLive});

  @override
  Widget build(BuildContext context) {
    // Newest on the right; missing readings are flat bars on the left.
    final padded = [
      ...List<double>.filled(
        VoiceRecordViewModel.liveBars - levels.length,
        0,
      ),
      ...levels,
    ];
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final level in padded) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              width: 4,
              height: 6 + level * 44,
              decoration: BoxDecoration(
                color: isLive && level > 0 ? dangerColor : waveformRest,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 3),
          ],
        ],
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isStop;

  const _RecordButton({required this.onTap, required this.isStop});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isStop ? 'Stop recording' : 'Start recording',
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Soft rings breathing out of the button while it waits.
            if (!isStop)
              const Positioned(
                left: -51,
                top: -51,
                width: 180,
                height: 180,
                child: AppLottie(AppLottieAsset.ripple),
              ),
            _buildButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildButton() {
    return SizedBox(
      width: 78,
      height: 78,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isStop ? dangerColor : null,
            gradient: isStop ? null : brandCardGradient,
            boxShadow: [
              BoxShadow(
                color: (isStop ? dangerColor : brandShadowTint)
                    .withValues(alpha: 0.7),
                offset: const Offset(0, 14),
                blurRadius: 26,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Center(
            child: SvgIcon(
              isStop ? SvgIcons.stop : SvgIcons.mic,
              size: isStop ? 30 : 32,
              color: surfaceWhite,
              fillColor: isStop ? surfaceWhite : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayDot extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;

  const _PlayDot({required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause' : 'Play',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: brandCardGradient,
          ),
          child: Center(
            child: SvgIcon(
              isPlaying ? SvgIcons.pause : SvgIcons.play,
              size: 18,
              color: surfaceWhite,
              fillColor: surfaceWhite,
            ),
          ),
        ),
      ),
    );
  }
}

const TextStyle _subtitle = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13.5,
  fontWeight: FontWeight.w400,
  color: inkSecondary,
);

const TextStyle _bigTime = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 40,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.8,
  color: inkPrimary,
  fontFeatures: [FontFeature.tabularFigures()],
);

const TextStyle _hint = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13.5,
  fontWeight: FontWeight.w400,
  color: inkSecondary,
);

const TextStyle _problem = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13.5,
  fontWeight: FontWeight.w500,
  color: dangerColor,
);

const TextStyle _duration = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  color: inkSecondary,
  fontFeatures: [FontFeature.tabularFigures()],
);

const TextStyle _quote = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13,
  height: 1.5,
  fontWeight: FontWeight.w400,
  color: inkPrimary,
);

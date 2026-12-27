import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/waveform_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The card that floats over the page while a voice note is loaded: play and
/// pause, a waveform to tap or drag to seek, the speed (1x, 1.5x, 2x), and
/// delete and close.
class VoicePlayerCard extends StatelessWidget {
  final VoiceNoteEntity note;
  final VoicePlaybackService playback;

  /// The note whose recording is being downloaded, so its button can show a
  /// spinner.
  final DataState<String?> fetchingId;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  const VoicePlayerCard({
    required this.note,
    required this.playback,
    required this.fetchingId,
    required this.onToggle,
    required this.onDelete,
    required this.onClose,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80143246),
            offset: Offset(0, 18),
            blurRadius: 34,
            spreadRadius: -14,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SvgIcon(SvgIcons.mic, size: 15, color: brandPrimary),
                const SizedBox(width: 8),
                const Text('Voice note', style: _heading),
                const SizedBox(width: 6),
                Text('· Page ${note.page}', style: _meta),
                const Spacer(),
                _SmallButton(
                  label: 'Delete voice note',
                  onTap: onDelete,
                  child: const StrokeIcon(
                    StrokeIcons.trash,
                    size: 16,
                    color: inkPrimary,
                  ),
                ),
                _SmallButton(
                  label: 'Close player',
                  onTap: onClose,
                  child: const SvgIcon(
                    SvgIcons.x,
                    size: 16,
                    color: inkPrimary,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6, top: 2),
              child: MultiStateBuilder(
                states: [
                  playback.currentId,
                  playback.isPlaying,
                  playback.isLoading,
                  playback.position,
                  playback.duration,
                  fetchingId,
                ],
                builder: (context, _, __) => _buildPlayer(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6, top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _caption(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _captionStyle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StateBuilder<double>(
                    state: playback.speed,
                    builder: (context, speed, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final option in VoicePlaybackService.speeds)
                          _SpeedChip(
                            label: _speedLabel(option),
                            isSelected: option == speed,
                            onTap: () => playback.setSpeed(option),
                          ),
                      ],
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

  Widget _buildPlayer() {
    final isCurrent = playback.currentId.value == note.id;
    final total = isCurrent && playback.duration.value > Duration.zero
        ? playback.duration.value
        : Duration(milliseconds: note.durationMs);
    final position = isCurrent ? playback.position.value : Duration.zero;
    final progress = total.inMilliseconds == 0
        ? 0.0
        : position.inMilliseconds / total.inMilliseconds;
    final busy =
        fetchingId.value == note.id || (isCurrent && playback.isLoading.value);
    return Row(
      children: [
        _PlayButton(
          isPlaying: isCurrent && playback.isPlaying.value,
          isBusy: busy,
          onTap: onToggle,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: WaveformBar(
            levels: note.waveform,
            progress: progress,
            onSeek: isCurrent
                ? (fraction) => playback.seek(
                      Duration(
                        milliseconds: (total.inMilliseconds * fraction).round(),
                      ),
                    )
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${_clock(position)} / ${_clock(total)}',
          style: _meta.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  String _caption() {
    final when = _when(note.createdAt);
    final name = note.label?.trim();
    return name == null || name.isEmpty ? when : '"$name" · $when';
  }
}

String _clock(Duration value) {
  final total = value.inSeconds;
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

String _speedLabel(double speed) {
  return speed == speed.roundToDouble() ? '${speed.round()}x' : '${speed}x';
}

String _when(DateTime time) {
  final now = DateTime.now();
  final sameDay =
      time.year == now.year && time.month == now.month && time.day == now.day;
  final clock = DateFormat('h:mm a').format(time);
  return sameDay
      ? 'Today, $clock'
      : '${DateFormat('MMM d').format(time)}, $clock';
}

class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final bool isBusy;
  final VoidCallback onTap;

  const _PlayButton({
    required this.isPlaying,
    required this.isBusy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause' : 'Play',
      child: GestureDetector(
        onTap: isBusy ? null : onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: brandCardGradient,
          ),
          child: Center(
            child: isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: surfaceWhite,
                    ),
                  )
                : SvgIcon(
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

class _SmallButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget child;

  const _SmallButton({
    required this.label,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 18,
        child: SizedBox(width: 34, height: 34, child: Center(child: child)),
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SpeedChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Speed $label',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsets.only(left: 4),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? brandPrimary : brandSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: _meta.copyWith(
              fontWeight: FontWeight.w600,
              color: isSelected ? surfaceWhite : brandPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

const TextStyle _heading = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 13.5,
  fontWeight: FontWeight.w600,
  color: inkPrimary,
);

const TextStyle _meta = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12.5,
  fontWeight: FontWeight.w400,
  color: inkSecondary,
);

const TextStyle _captionStyle = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12.5,
  fontWeight: FontWeight.w400,
  color: inkTertiary,
);

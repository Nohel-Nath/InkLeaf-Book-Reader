import 'package:flutter/material.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/waveform_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/svg_icon/svg_icons.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// A voice note in the Marks and notes list: a play button, its name, a
/// waveform that can be tapped or dragged to seek, and an arrow that opens the
/// note on its page.
class VoiceMarkCard extends StatelessWidget {
  final VoiceNoteEntity note;
  final VoicePlaybackService playback;

  /// The note whose recording is being downloaded.
  final DataState<String?> fetchingId;
  final VoidCallback onToggle;
  final VoidCallback onOpenOnPage;

  const VoiceMarkCard({
    required this.note,
    required this.playback,
    required this.fetchingId,
    required this.onToggle,
    required this.onOpenOnPage,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceWhite,
          borderRadius: BorderRadius.circular(20),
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
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: MultiStateBuilder(
            states: [
              playback.currentId,
              playback.isPlaying,
              playback.isLoading,
              playback.position,
              playback.duration,
              fetchingId,
            ],
            builder: (context, _, __) => _buildRow(),
          ),
        ),
      ),
    );
  }

  Widget _buildRow() {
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
    final name = note.label?.trim();
    final text = name != null && name.isNotEmpty
        ? name
        : (note.quote?.trim().isNotEmpty ?? false)
            ? '"${note.quote!.trim()}"'
            : 'Voice note';

    return Row(
      children: [
        Semantics(
          button: true,
          label: isCurrent && playback.isPlaying.value ? 'Pause' : 'Play',
          child: GestureDetector(
            onTap: busy ? null : onToggle,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: brandCardGradient,
              ),
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: surfaceWhite,
                        ),
                      )
                    : SvgIcon(
                        isCurrent && playback.isPlaying.value
                            ? SvgIcons.pause
                            : SvgIcons.play,
                        size: 16,
                        color: surfaceWhite,
                        fillColor: surfaceWhite,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Voice note · ${_clock(Duration(milliseconds: note.durationMs))}',
                style: _kind,
              ),
              const SizedBox(height: 2),
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _text,
              ),
              const SizedBox(height: 4),
              WaveformBar(
                levels: note.waveform,
                progress: progress,
                height: 24,
                onSeek: isCurrent
                    ? (fraction) => playback.seek(
                          Duration(
                            milliseconds:
                                (total.inMilliseconds * fraction).round(),
                          ),
                        )
                    : null,
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Open on page ${note.page}',
          child: InkResponse(
            onTap: onOpenOnPage,
            radius: 20,
            child: const SizedBox(
              width: 34,
              height: 34,
              child: Center(
                child: Icon(Icons.chevron_right_rounded, color: inkPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _clock(Duration value) {
  final total = value.inSeconds;
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

const TextStyle _kind = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: inkSecondary,
);

const TextStyle _text = TextStyle(
  fontFamily: fontFamilyOutfit,
  fontSize: 14.5,
  height: 1.4,
  fontWeight: FontWeight.w400,
  color: inkPrimary,
);

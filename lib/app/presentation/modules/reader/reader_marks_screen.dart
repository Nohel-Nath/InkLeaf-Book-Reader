import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/annotation_entity.dart';
import 'package:inkleaf/app/domain/entities/voice_note_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/marks_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/mark_card.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/marks_color_filter.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/marks_filter_chips.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/voice_mark_card.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// The Marks and notes screen of the Reader: everything the reader has drawn
/// or written in this book, grouped by page, with chips and a colour filter.
///
/// Tapping a mark closes the screen and hands its page back to the Reader,
/// which goes to it.
class ReaderMarksScreen extends StatefulWidget {
  /// The book's title, shown under "Marks and notes".
  final String bookTitle;

  /// The reader's marks in this book.
  final List<AnnotationEntity> marks;

  /// The reader's voice notes in this book.
  final List<VoiceNoteEntity> voiceNotes;

  const ReaderMarksScreen({
    required this.bookTitle,
    required this.marks,
    this.voiceNotes = const [],
    super.key,
  });

  @override
  State<ReaderMarksScreen> createState() => _ReaderMarksScreenState();
}

class _ReaderMarksScreenState extends ScreenState<ReaderMarksScreen> {
  late final MarksViewModel vm = factoryViewModel(MarksViewModel.new);

  @override
  void initializeListener() {
    vm.message.addListener(_onMessage);
  }

  @override
  void removeListener() {
    vm.message.removeListener(_onMessage);
  }

  @override
  void initState() {
    super.initState();
    vm.setMarks(widget.marks);
    vm.setVoiceNotes(widget.voiceNotes);
  }

  void _onMessage() {
    final text = vm.message.value;
    if (mounted && text != null) showError(message: text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenAppBar(
              title: 'Marks and notes',
              subtitle: widget.bookTitle,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: MultiStateBuilder(
                states: [vm.marks, vm.voiceNotes, vm.filter, vm.color],
                builder: (context, _, __) => _buildBody(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // The page headings and the marks under them, in one flat list.
    final items = <Object>[
      for (final group in vm.groups) ...[group.key, ...group.value],
    ];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarksFilterChips(
                      selected: vm.filter.value,
                      countOf: vm.countOf,
                      onSelected: vm.selectFilter,
                    ),
                    MarksColorFilter(
                      colors: vm.colors,
                      selected: vm.color.value,
                      onSelected: vm.toggleColor,
                    ),
                  ],
                ),
              ),
              if (items.isEmpty)
                SliverToBoxAdapter(child: _buildEmpty())
              else
                SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (item is int) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 20, left: 4),
                        child: Text('Page $item', style: groupLabel),
                      );
                    }
                    if (item is VoiceNoteEntity) {
                      return VoiceMarkCard(
                        note: item,
                        playback: vm.player.playback,
                        fetchingId: vm.player.fetchingId,
                        onToggle: () => vm.togglePlay(item),
                        onOpenOnPage: () => context.pop(item.page),
                      );
                    }
                    final mark = item as AnnotationEntity;
                    return MarkCard(
                      mark: mark,
                      onTap: () => context.pop(mark.page),
                    );
                  },
                ),
              if (items.isNotEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: Text(
                      'Tap a mark to go to its page.',
                      textAlign: TextAlign.center,
                      style: footHint,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    final noMarksAtAll = vm.marks.value.isEmpty && vm.voiceNotes.value.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 40, 12, 0),
      child: Column(
        children: [
          Text(
            noMarksAtAll ? 'No marks yet' : 'Nothing to show here',
            textAlign: TextAlign.center,
            style: dialogTitle,
          ),
          const SizedBox(height: 8),
          Text(
            noMarksAtAll
                ? 'Use Draw, select text, or record a voice note in the reader. '
                    'Your marks will be listed here.'
                : 'No marks match this filter. Try another chip or colour.',
            textAlign: TextAlign.center,
            style: footHint,
          ),
        ],
      ),
    );
  }
}

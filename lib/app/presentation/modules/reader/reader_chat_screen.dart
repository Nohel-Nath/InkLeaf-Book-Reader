import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/page_text_loader.dart';
import 'package:inkleaf/app/core/services/pdf_page_text_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_message_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_chat_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/reader_chat_view_model.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/chat_bubble.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/chat_composer.dart';
import 'package:inkleaf/app/presentation/modules/reader/widget/thinking_indicator.dart';
import 'package:inkleaf/app/presentation/shared/widget/motion/rise_in.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';

/// One chat about the book. A page number in an answer closes the screen and
/// hands that page back to the Reader.
class ReaderChatScreen extends StatefulWidget {
  final ReaderChatArgs args;

  /// Gives the text of a page. Left out, the text is read from the book's
  /// PDF; tests pass their own.
  final PageTextLoader? loadPageText;

  const ReaderChatScreen({required this.args, this.loadPageText, super.key});

  @override
  State<ReaderChatScreen> createState() => _ReaderChatScreenState();
}

class _ReaderChatScreenState extends ScreenState<ReaderChatScreen> {
  late final ReaderChatViewModel vm = factoryViewModel(ReaderChatViewModel.new);
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  /// Ids of the messages that were already there when the chat opened. Only
  /// messages that arrive after that rise into place.
  Set<String>? _openingMessageIds;

  static const List<String> _quickPrompts = [
    'Summarise the whole book',
    'Explain this page',
    'Summarise this chapter',
  ];

  @override
  void initializeListener() {
    vm.errorMessage.addListener(_onError);
    vm.messages.addListener(_scrollToEnd);
    vm.isSending.addListener(_scrollToEnd);
  }

  @override
  void removeListener() {
    vm.errorMessage.removeListener(_onError);
    vm.messages.removeListener(_scrollToEnd);
    vm.isSending.removeListener(_scrollToEnd);
  }

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    vm.attach(
      bookId: args.bookId,
      pageCount: args.pageCount,
      currentPage: args.currentPage,
      loadPageText:
          widget.loadPageText ?? PdfPageTextReader(args.filePath).read,
      threadId: args.threadId,
      quote: args.quote,
    );
    vm.start();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onError() {
    final message = vm.errorMessage.value;
    if (message == null || !mounted) return;
    // Not showError: a snack bar with a button stays up until it is closed,
    // and this one should go away by itself after 3 seconds.
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          persist: false,
          action: SnackBarAction(label: 'Retry', onPressed: vm.retry),
        ),
      );
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendTyped() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    vm.send(text);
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
              title: 'Ask AI',
              subtitle: widget.args.bookTitle,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: MultiStateBuilder(
                states: [
                  vm.messages,
                  vm.isLoadingHistory,
                  vm.isSending,
                  vm.progress,
                ],
                builder: (context, _, __) => _buildMessages(),
              ),
            ),
            MultiStateBuilder(
              states: [vm.progress, vm.hasNoText, vm.isSending],
              builder: (context, _, __) => _buildFooter(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages() {
    final messages = vm.messages.value;
    final showWelcome = messages.isEmpty && !vm.isLoadingHistory.value;
    if (!vm.isLoadingHistory.value) {
      _openingMessageIds ??= {for (final m in messages) m.id};
    }
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(dimen_18, dimen_4, dimen_18, dimen_12),
      children: [
        _ContextChip(page: widget.args.currentPage),
        if (vm.isLoadingHistory.value)
          const Padding(
            padding: EdgeInsets.only(top: dimen_24),
            child:
                Center(child: CircularProgressIndicator(color: brandPrimary)),
          ),
        if (showWelcome) ..._buildWelcome(),
        for (final message in messages) _buildMessage(message),
        if (vm.isSending.value)
          ThinkingIndicator(
            label: vm.progress.value.isEmpty ? 'Thinking' : vm.progress.value,
          ),
      ],
    );
  }

  Widget _buildMessage(ChatMessageEntity message) {
    final bubble = ChatBubble(
      message: message,
      onPageTap: (page) => context.pop(page),
    );
    final isNew = _openingMessageIds != null &&
        !_openingMessageIds!.contains(message.id);
    return isNew ? RiseIn(key: ObjectKey(message), child: bubble) : bubble;
  }

  List<Widget> _buildWelcome() {
    return [
      const SizedBox(height: dimen_12),
      Text(
        vm.quote == null
            ? 'Ask me anything about this book.'
            : 'Ask about the text you selected.',
        style: cardTitle,
      ),
      if (vm.quote != null)
        Padding(
          padding: const EdgeInsets.only(top: dimen_8),
          child: Text('“${vm.quote}”', style: noteText),
        ),
      const SizedBox(height: dimen_12),
      Wrap(
        spacing: dimen_8,
        runSpacing: dimen_8,
        children: [
          for (final prompt in _quickPrompts)
            ActionChip(
              label: Text(prompt, style: linkText),
              backgroundColor: surfaceWhite,
              side: BorderSide.none,
              onPressed: () => vm.send(prompt),
            ),
        ],
      ),
    ];
  }

  Widget _buildFooter() {
    if (vm.hasNoText.value) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(dimen_30, dimen_8, dimen_30, dimen_30),
        child: Text(
          "This book has no readable text, so AI can't answer questions about it.",
          textAlign: TextAlign.center,
          style: footHint,
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (vm.progress.value.isNotEmpty && !vm.isSending.value)
          Padding(
            padding: const EdgeInsets.only(bottom: dimen_4),
            child: Text(vm.progress.value, style: footHint),
          ),
        ChatComposer(
          controller: _input,
          enabled: !vm.isSending.value,
          onSend: _sendTyped,
        ),
      ],
    );
  }
}

/// "You're on page N", under the title.
class _ContextChip extends StatelessWidget {
  final int page;

  const _ContextChip({required this.page});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: dimen_12, vertical: dimen_6),
        decoration: BoxDecoration(
          color: brandSoft,
          borderRadius: BorderRadius.circular(dimen_20),
        ),
        child: Text("You're on page $page", style: fieldHint),
      ),
    );
  }
}

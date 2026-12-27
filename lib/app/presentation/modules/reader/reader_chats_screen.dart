import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/chat_thread_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/reader_chat_args.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/reader_chats_view_model.dart';
import 'package:inkleaf/app/presentation/shared/widget/confirm_delete_dialog.dart';
import 'package:inkleaf/app/presentation/shared/widget/lottie/app_lottie.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/utils/time_ago.dart';

/// The Ask AI screen: "Start a new chat" and the reader's saved chats about
/// this book. If a page is chosen in a chat, it is handed back to the Reader.
class ReaderChatsScreen extends StatefulWidget {
  final ReaderChatArgs args;

  const ReaderChatsScreen({required this.args, super.key});

  @override
  State<ReaderChatsScreen> createState() => _ReaderChatsScreenState();
}

class _ReaderChatsScreenState extends ScreenState<ReaderChatsScreen> {
  late final ReaderChatsViewModel vm =
      factoryViewModel(ReaderChatsViewModel.new);

  @override
  void initState() {
    super.initState();
    vm.load(widget.args.bookId);
  }

  /// Opens a chat (a new one when [threadId] is null). A page chosen there
  /// closes this screen too and goes back to the Reader.
  Future<void> _open({String? threadId}) async {
    final args = widget.args;
    final page = await context.pushNamed<int>(
      AppRoutes.readerChat.name,
      extra: ReaderChatArgs(
        bookId: args.bookId,
        bookTitle: args.bookTitle,
        filePath: args.filePath,
        pageCount: args.pageCount,
        currentPage: args.currentPage,
        threadId: threadId,
      ),
    );
    if (!mounted) return;
    if (page != null) {
      context.pop(page);
      return;
    }
    vm.load(args.bookId);
  }

  Future<void> _confirmDelete(ChatThreadEntity thread) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Delete this chat?',
      message: '"${thread.title}" and its messages will be removed. '
          "You can't undo this.",
    );
    if (!confirmed || !mounted) return;
    final error = await vm.delete(thread);
    if (mounted && error != null) showError(message: error);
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
                states: [vm.threads, vm.loadError],
                builder: (context, _, __) => _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final threads = vm.threads.value;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        dimen_18,
        dimen_4,
        dimen_18,
        dimen_24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _NewChatCard(onTap: () => _open()),
        const SizedBox(height: dimen_16),
        if (threads == null)
          const Padding(
            padding: EdgeInsets.only(top: dimen_24),
            child:
                Center(child: CircularProgressIndicator(color: brandPrimary)),
          )
        else ...[
          if (threads.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(left: dimen_4, bottom: dimen_10),
              child: Text('Your chats', style: groupLabel),
            ),
          for (final thread in threads)
            _ThreadTile(
              thread: thread,
              onTap: () => _open(threadId: thread.id),
              onLongPress: () => _confirmDelete(thread),
            ),
          if (vm.loadError.value != null)
            Padding(
              padding: const EdgeInsets.only(top: dimen_12),
              child: Column(
                children: [
                  Text(
                    vm.loadError.value!,
                    textAlign: TextAlign.center,
                    style: footHint,
                  ),
                  TextButton(
                    onPressed: () => vm.load(widget.args.bookId),
                    child: const Text('Try again', style: linkText),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(top: dimen_16),
            child: Text(
              'Chats are saved for this book and only you can see them. '
              'Press and hold a chat to delete it.',
              textAlign: TextAlign.center,
              style: footHint,
            ),
          ),
        ],
      ],
    );
  }
}

class _NewChatCard extends StatelessWidget {
  final VoidCallback onTap;

  const _NewChatCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: surfaceWhite,
      borderRadius: BorderRadius.circular(dimen_18),
      child: InkWell(
        borderRadius: BorderRadius.circular(dimen_18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(dimen_16),
          child: Row(
            children: [
              Container(
                width: dimen_42,
                height: dimen_42,
                decoration: const BoxDecoration(
                  gradient: brandGradient,
                  shape: BoxShape.circle,
                ),
                // A slowly turning spark; the plain icon stands in until it loads.
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: AppLottie(
                      AppLottieAsset.spark,
                      fallback: Icon(Icons.auto_awesome, color: Colors.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: dimen_14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Start a new chat', style: cardTitle),
                    Text('Ask anything about this book', style: fieldHint),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  final ChatThreadEntity thread;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ThreadTile({
    required this.thread,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: dimen_10),
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(dimen_16),
        child: InkWell(
          borderRadius: BorderRadius.circular(dimen_16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(dimen_14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    thread.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: cardTitle,
                  ),
                ),
                const SizedBox(width: dimen_10),
                Text(timeAgo(thread.updatedAt, DateTime.now()),
                    style: fieldHint,),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

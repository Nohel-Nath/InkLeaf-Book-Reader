import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/core/model/upload_session.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/reader/model/guest_reader_args.dart';
import 'package:inkleaf/app/presentation/modules/upload/view_model/uploading_view_model.dart';
import 'package:inkleaf/app/presentation/modules/upload/widget/upload_progress_ring.dart';
import 'package:inkleaf/app/presentation/modules/upload/widget/upload_steps_card.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/soft_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/screen_app_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Shows how far a book upload has got, step by step. The reader can leave
/// it, and the upload carries on; the book appears on Home when it is ready.
class UploadingScreen extends StatefulWidget {
  final bool openReaderWhenReady;
  const UploadingScreen({this.openReaderWhenReady = false, super.key});

  @override
  State<UploadingScreen> createState() => _UploadingScreenState();
}

class _UploadingScreenState extends ScreenState<UploadingScreen> {
  late final UploadingViewModel vm = factoryViewModel(UploadingViewModel.new);
  bool _openedReader = false;

  @override
  void initializeListener() {
    vm.session.addListener(_onSessionChanged);
  }

  @override
  void removeListener() {
    vm.session.removeListener(_onSessionChanged);
  }

  void _onSessionChanged() {
    if (!widget.openReaderWhenReady || _openedReader || !mounted) return;
    final session = vm.session.value;
    if (session == null) return;

    // A PDF opened with "Open with" while offline cannot be uploaded: read
    // the original file instead, in the same read-only Reader a guest gets.
    if (vm.isOffline(session)) {
      _openedReader = true;
      context.pushReplacementNamed(
        AppRoutes.guestReader.name,
        extra: GuestReaderArgs(
          document: PickedDocument(
            name: session.draft.fileName,
            path: session.draft.filePath,
            sizeBytes: session.draft.fileSizeBytes,
          ),
          leaveToRouteName: AppRoutes.home.name,
        ),
      );
      return;
    }

    final bookId = session.progress.bookId;
    if (bookId == null || !vm.isReady(session)) return;
    _openedReader = true;
    // Replaces this screen, so Back from the Reader goes where the reader
    // was before.
    context.pushReplacementNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': bookId},
    );
  }

  @override
  void initState() {
    super.initState();
    // With no upload to show (for example after the app was restarted), there
    // is nothing to do here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && vm.session.value == null) _goHome();
      // A small book may already be ready before this screen listens.
      _onSessionChanged();
    });
  }

  void _goHome() => context.goNamed(AppRoutes.home.name);

  void _onCancelTapped() {
    vm.cancel();
    context.pushReplacementNamed(AppRoutes.addBook.name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: StateBuilder<UploadSession?>(
          state: vm.session,
          builder: (context, session, _) {
            if (session == null) return const SizedBox.shrink();
            return _buildContent(session);
          },
        ),
      ),
    );
  }

  Widget _buildContent(UploadSession session) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final (coverStart, coverEnd) = vm.coverColorsOf(session);
    return Column(
      children: [
        ScreenAppBar(title: 'Uploading', onBack: _goHome),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              dimen_18,
              dimen_4,
              dimen_18,
              dimen_24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UploadProgressRing(
                  progress: vm.progressOf(session),
                  percent: vm.percentOf(session),
                  stepLabel: vm.labelOf(session),
                  bookTitle: vm.titleOf(session),
                  coverStart: coverStart,
                  coverEnd: coverEnd,
                ),
                const SizedBox(height: dimen_14),
                UploadStepsCard(steps: vm.stepsOf(session)),
                _buildNote(session),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            dimen_18,
            dimen_12,
            dimen_18,
            math.max(28, bottomInset),
          ),
          child: _buildActions(session),
        ),
      ],
    );
  }

  /// The line under the checklist: the reason for a failure, or what to
  /// expect.
  Widget _buildNote(UploadSession session) {
    if (vm.isFailed(session)) {
      return Container(
        margin: const EdgeInsets.only(top: dimen_14),
        padding: const EdgeInsets.symmetric(
          horizontal: dimen_16,
          vertical: dimen_14,
        ),
        decoration: BoxDecoration(
          color: dangerSoft,
          borderRadius: BorderRadius.circular(dimen_18),
        ),
        child: Text(vm.failureMessageOf(session), style: fieldError),
      );
    }
    final text = vm.isReady(session)
        ? 'Your book is ready. You can find it on Home.'
        : "You can leave this screen. The book appears on Home when it's "
            'ready.';
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Text(text, textAlign: TextAlign.center, style: footHint),
    );
  }

  Widget _buildActions(UploadSession session) {
    if (vm.isReady(session)) {
      return AuthButton(label: 'Back to Home', onPressed: _goHome);
    }
    if (vm.isFailed(session)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthButton(label: 'Try again', onPressed: vm.retry),
          const SizedBox(height: dimen_12),
          SoftButton(label: 'Back to Home', isWhite: true, onPressed: _goHome),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftButton(label: 'Back to Home', isWhite: true, onPressed: _goHome),
        const SizedBox(height: dimen_12),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onCancelTapped,
          child: const Center(
            child: Text('Cancel upload', style: dangerLinkLabel),
          ),
        ),
      ],
    );
  }
}

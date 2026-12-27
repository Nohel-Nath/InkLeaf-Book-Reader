import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/model/picked_document.dart';
import 'package:inkleaf/app/domain/entities/free_reason.dart';
import 'package:inkleaf/app/domain/entities/review_request_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_add_classic_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/free_reason_options.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_text_field.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/utils/file_size_format.dart';

/// Form for adding a free classic book to Explore.
class AdminAddClassicScreen extends StatefulWidget {
  /// A reader's request to share a published book. Its details fill the form
  /// and its PDF is used as it is, so it is not uploaded again.
  final ReviewRequestEntity? request;

  const AdminAddClassicScreen({this.request, super.key});

  @override
  State<AdminAddClassicScreen> createState() => _AdminAddClassicScreenState();
}

class _AdminAddClassicScreenState extends ScreenState<AdminAddClassicScreen> {
  late final AdminAddClassicViewModel vm = factoryViewModel(
    () => AdminAddClassicViewModel(request: widget.request),
  );

  Future<void> _onPublishTapped() async {
    FocusScope.of(context).unfocus();

    final book = await vm.publish();
    if (!mounted) return;

    if (book != null) {
      final warning = vm.followUpWarning;
      if (warning != null) showError(message: warning);
      context.goNamed(AppRoutes.adminAdded.name, extra: book.title);
      return;
    }
    final message = vm.errorMessage;
    if (message != null) showError(message: message);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AdminAppBar(
              title: 'Add a classic book',
              onBack: () => context.pop(),
            ),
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
                    if (widget.request != null) const _RequestNote(),
                    MultiStateBuilder(
                      states: [vm.file, vm.fileError],
                      builder: (context, values, _) {
                        return _FileDrop(
                          file: vm.file.value,
                          errorText: vm.fileError.value,
                          onChoose: vm.chooseFile,
                          usesSubmittedFile: vm.usesSubmittedFile,
                          submittedSizeBytes: vm.submittedFileSizeBytes,
                        );
                      },
                    ),
                    StateBuilder<String?>(
                      state: vm.titleError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Title',
                        placeholder: 'Book title',
                        icon: StrokeIcons.book,
                        controller: vm.title,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.authorError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Author',
                        placeholder: 'Author name',
                        icon: StrokeIcons.feather,
                        controller: vm.author,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.editionError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Edition or translation (optional)',
                        placeholder: 'For example, Samuel Moore translation',
                        icon: StrokeIcons.openBook,
                        controller: vm.edition,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.publisherError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Publisher (optional)',
                        placeholder: 'Publisher name',
                        icon: StrokeIcons.library,
                        controller: vm.publisher,
                        errorText: error,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.publicationYearError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'Publication year of this edition (optional)',
                        placeholder: 'Year',
                        icon: StrokeIcons.clock,
                        controller: vm.publicationYear,
                        errorText: error,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    StateBuilder<String?>(
                      state: vm.yearError,
                      builder: (context, error, _) => AuthTextField(
                        label: 'First published',
                        placeholder: 'Year',
                        icon: StrokeIcons.clock,
                        controller: vm.firstPublished,
                        errorText: error,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    StateBuilder<FreeReason>(
                      state: vm.reason,
                      builder: (context, selected, _) => FreeReasonOptions(
                        selected: selected,
                        onSelected: vm.selectReason,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _CopyrightTip(),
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
              child: StateBuilder<bool>(
                state: vm.isPublishing,
                builder: (context, isPublishing, _) => AuthButton(
                  label: 'Publish to Explore',
                  icon: StrokeIcons.globe,
                  isLoading: isPublishing,
                  onPressed: isPublishing ? null : _onPublishTapped,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The chosen PDF with its size and a Change button, in a dashed box. Before
/// a file is chosen it invites the admin to pick one. When the book comes
/// from a reader's request, it shows the reader's submitted PDF as ready to
/// use instead, and Change picks a different file.
class _FileDrop extends StatelessWidget {
  final PickedDocument? file;
  final String? errorText;
  final VoidCallback onChoose;
  final bool usesSubmittedFile;
  final int? submittedSizeBytes;

  const _FileDrop({
    required this.file,
    required this.errorText,
    required this.onChoose,
    required this.usesSubmittedFile,
    required this.submittedSizeBytes,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = file;
    final hasFile = chosen != null || usesSubmittedFile;
    final hasError = errorText != null;
    return Padding(
      padding: const EdgeInsets.only(top: dimen_6, bottom: dimen_22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(
            foregroundPainter: _DashedBorderPainter(
              color: hasError ? dangerColor : dropBorder,
              radius: 22,
              strokeWidth: 2,
            ),
            child: Container(
              padding: const EdgeInsets.all(dimen_16),
              decoration: BoxDecoration(
                color: surfaceWhite,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Container(
                    width: dimen_46,
                    height: dimen_54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: hasFile ? dangerSoft : brandSoft,
                      borderRadius: BorderRadius.circular(dimen_10),
                    ),
                    child: !hasFile
                        ? const StrokeIcon(
                            StrokeIcons.upload,
                            size: dimen_22,
                            color: brandPrimary,
                          )
                        : const Text('PDF', style: fileBadgeLabel),
                  ),
                  const SizedBox(width: dimen_14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chosen?.name ??
                              (usesSubmittedFile
                                  ? "Reader's submitted PDF"
                                  : 'Choose the book PDF'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: fileName,
                        ),
                        const SizedBox(height: dimen_2),
                        Text(
                          chosen != null
                              ? '${formatFileSize(chosen.sizeBytes)}, '
                                  'ready to upload'
                              : usesSubmittedFile
                                  ? '${submittedSizeBytes == null ? '' : '${formatFileSize(submittedSizeBytes!)}, '}'
                                      'copied when you publish'
                                  : 'PDF only, up to 50 MB',
                          style: fieldHint,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: dimen_14),
                  Material(
                    color: brandSoft,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onChoose,
                      child: Container(
                        height: 34,
                        padding:
                            const EdgeInsets.symmetric(horizontal: dimen_16),
                        alignment: Alignment.center,
                        child: Text(
                          hasFile ? 'Change' : 'Choose',
                          style: smallButtonLabel.copyWith(
                            color: brandPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: dimen_7),
            Text(errorText!, style: fieldError),
          ],
        ],
      ),
    );
  }
}

/// Shown when the form was opened from a reader's request: where the details
/// and the PDF come from, and what to check.
class _RequestNote extends StatelessWidget {
  const _RequestNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: dimen_14),
      padding: const EdgeInsets.symmetric(
        horizontal: dimen_16,
        vertical: dimen_14,
      ),
      decoration: BoxDecoration(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StrokeIcon(StrokeIcons.book, size: dimen_19, color: brandPrimary),
          SizedBox(width: dimen_12),
          Expanded(
            child: Text(
              "Filled in from a reader's request. Check the details and the "
              'copyright, then enter the year it was first published. The '
              "reader's own book stays private and is not changed.",
              style: softBannerText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reminder about using the original text only.
class _CopyrightTip extends StatelessWidget {
  const _CopyrightTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: dimen_16,
        vertical: dimen_14,
      ),
      decoration: BoxDecoration(
        color: warnSoft,
        borderRadius: BorderRadius.circular(dimen_18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StrokeIcon(StrokeIcons.shield, size: dimen_19, color: warnInk),
          SizedBox(width: dimen_12),
          Expanded(
            child: Text(
              "Use the original text only, without a publisher's cover, "
              'introduction or notes. Copyright rules differ by country.',
              style: tipText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded rectangle outline made of dashes.
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;

  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            inset,
            inset,
            size.width - strokeWidth,
            size.height - strokeWidth,
          ),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    const dash = 6.0;
    const gap = 5.0;
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            math.min(distance + dash, metric.length),
          ),
          paint,
        );
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

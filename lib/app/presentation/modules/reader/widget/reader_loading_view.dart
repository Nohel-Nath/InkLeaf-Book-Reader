import 'package:flutter/material.dart';
import 'package:inkleaf/app/domain/entities/book_content_progress.dart';
import 'package:inkleaf/app/presentation/shared/widget/arc_spinner.dart';
import 'package:inkleaf/app/presentation/shared/widget/book/progress_bar.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/utils/file_size_format.dart';

/// Shown while the book is being found and, on the first open, downloaded.
class ReaderLoadingView extends StatelessWidget {
  final BookContentProgress progress;

  const ReaderLoadingView({required this.progress, super.key});

  String get _caption {
    if (progress.stage != BookContentStage.downloading) {
      return 'Getting your book ready';
    }
    final received = formatFileSize(progress.receivedBytes);
    final total = progress.totalBytes;
    return total == null
        ? 'Downloading $received'
        : 'Downloading $received of ${formatFileSize(total)}';
  }

  @override
  Widget build(BuildContext context) {
    final fraction = progress.fraction;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ArcSpinner(
              size: 36,
              strokeWidth: 3.5,
              trackColor: spinnerTrack,
              arcColor: brandPrimary,
            ),
            const SizedBox(height: 18),
            const Text('Opening your book', style: dialogTitle),
            const SizedBox(height: 8),
            Text(_caption, textAlign: TextAlign.center, style: dialogBody),
            if (fraction != null) ...[
              const SizedBox(height: 18),
              SizedBox(width: 220, child: ProgressBar(value: fraction)),
            ],
          ],
        ),
      ),
    );
  }
}

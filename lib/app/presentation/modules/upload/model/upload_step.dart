import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';

enum UploadStepStatus { done, active, pending, failed }

/// One line of the upload checklist.
class UploadStep {
  final String title;
  final String? caption;
  final UploadStepStatus status;

  /// The icon a step that has not started yet shows.
  final StrokeIcons? pendingIcon;

  const UploadStep({
    required this.title,
    required this.status,
    this.caption,
    this.pendingIcon,
  });
}

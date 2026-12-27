import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/get_open_reports_use_case.dart';
import 'package:inkleaf/app/domain/use_case/resolve_report_use_case.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/reported_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class AdminReportsViewModel extends ViewModel {
  final GetOpenReportsUseCase _getReports = getIt<GetOpenReportsUseCase>();
  final ResolveReportUseCase _resolve = getIt<ResolveReportUseCase>();

  /// The reported items. Loading, failure and the list (empty when nothing
  /// is reported) come through this state.
  late final CommandState<List<ReportedItem>> items =
      createCommandState<List<ReportedItem>>();

  /// The items as last loaded. A reload keeps showing them.
  List<ReportedItem>? lastItems;

  String get loadErrorMessage {
    final error = items.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(error);
  }

  /// How many reported items are open.
  int get open => lastItems?.length ?? 0;

  Future<void> load() {
    return items.executeExact(
      action: () async {
        final result = await _getReports();
        final now = DateTime.now();
        return switch (result) {
          Ok(:final value) => [
              for (final item in value) ReportedItem.fromEntity(item, now: now),
            ],
          Error(:final error) => throw error,
        };
      },
      onSuccess: (loaded) => lastItems = loaded,
    );
  }

  /// Dismisses the reports on [item]; it stays in Explore. Returns null on
  /// success, or a message to show.
  Future<String?> dismiss(ReportedItem item) async {
    final result = await _resolve.dismiss(item.bookId);
    return _afterDecision(result);
  }

  /// Removes [item] from Explore (it becomes private, with the latest report
  /// reason for its owner). Returns null on success, or a message to show.
  Future<String?> remove(ReportedItem item) async {
    final result = await _resolve.remove(
      item.bookId,
      reason: 'Removed after a report: ${item.latestReason}',
    );
    return _afterDecision(result);
  }

  Future<String?> _afterDecision(Result<void> result) async {
    switch (result) {
      case Ok():
        await load();
        return null;
      case Error(:final error):
        return bookErrorMessage(error);
    }
  }
}

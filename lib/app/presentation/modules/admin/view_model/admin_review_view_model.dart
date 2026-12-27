import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/decide_review_request_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_review_requests_use_case.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/review_request_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class AdminReviewViewModel extends ViewModel {
  final GetReviewRequestsUseCase _getRequests =
      getIt<GetReviewRequestsUseCase>();
  final DecideReviewRequestUseCase _decide =
      getIt<DecideReviewRequestUseCase>();

  /// The requests waiting for a decision. Loading, failure and the list
  /// (empty when nothing is waiting) come through this state.
  late final CommandState<List<ReviewRequestItem>> requests =
      createCommandState<List<ReviewRequestItem>>();

  /// The requests as last loaded. A reload keeps showing them.
  List<ReviewRequestItem>? lastRequests;

  /// Ids of the books approved in this visit, shown as "Approved and live in
  /// Explore" until the screen is left or reloaded.
  late final MutableSetState<String> approved;

  @override
  void onInit() {
    super.onInit();
    approved = createMutableSetState<String>(initialValue: {});
  }

  String get loadErrorMessage {
    final error = requests.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(error);
  }

  /// How many requests still wait for a decision.
  int get waiting {
    final all = lastRequests;
    if (all == null) return 0;
    return all.where((r) => !approved.value.contains(r.bookId)).length;
  }

  Future<void> load() {
    return requests.executeExact(
      action: () async {
        final result = await _getRequests();
        final now = DateTime.now();
        return switch (result) {
          Ok(:final value) => [
              for (final r in value) ReviewRequestItem.fromEntity(r, now: now),
            ],
          Error(:final error) => throw error,
        };
      },
      onSuccess: (loaded) {
        lastRequests = loaded;
        approved.value = {};
      },
    );
  }

  /// Approves [request]: the book becomes public. Returns null on success, or
  /// a message to show.
  Future<String?> approve(ReviewRequestItem request) async {
    final result = await _decide.approve(request.bookId);
    return switch (result) {
      Ok() => _markApproved(request),
      Error(:final error) => bookErrorMessage(error),
    };
  }

  String? _markApproved(ReviewRequestItem request) {
    approved.add(request.bookId);
    return null;
  }

  /// Rejects [request]: the book goes back to private with [reason] (and
  /// the optional [message]) for its owner. Returns null on success, or a
  /// message to show.
  Future<String?> reject(
    ReviewRequestItem request, {
    required String reason,
    String? message,
  }) async {
    final text = message?.trim();
    final stored = text == null || text.isEmpty ? reason : '$reason\n$text';
    final result = await _decide.reject(request.bookId, reason: stored);
    switch (result) {
      case Ok():
        lastRequests = [
          for (final r in lastRequests ?? const <ReviewRequestItem>[])
            if (r.bookId != request.bookId) r,
        ];
        await load();
        return null;
      case Error(:final error):
        return bookErrorMessage(error);
    }
  }
}

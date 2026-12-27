import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/review_request_item.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_review_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/reject_request_sheet.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/review_request_card.dart';
import 'package:inkleaf/app/presentation/shared/widget/load_failed_view.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Sharing requests waiting for the admin's decision.
class AdminReviewScreen extends StatefulWidget {
  const AdminReviewScreen({super.key});

  @override
  State<AdminReviewScreen> createState() => _AdminReviewScreenState();
}

class _AdminReviewScreenState extends ScreenState<AdminReviewScreen> {
  late final AdminReviewViewModel vm = factoryViewModel(
    AdminReviewViewModel.new,
  );

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  Future<void> _approve(ReviewRequestItem request) async {
    // A published book is not published as the reader's own book: the admin
    // adds it as a classic from the request, using its PDF.
    if (request.isPublishedBook) {
      await context.pushNamed(
        AppRoutes.adminAddClassic.name,
        extra: request.entity,
      );
      if (mounted) vm.load();
      return;
    }

    showLoading();
    final error = await vm.approve(request);
    if (!mounted) return;
    hideLoading();
    if (error != null) showError(message: error);
  }

  Future<void> _reject(ReviewRequestItem request) async {
    final decision = await RejectRequestSheet.show(context, request);
    if (!mounted || decision == null) return;

    showLoading();
    final error = await vm.reject(
      request,
      reason: decision.reason,
      message: decision.message,
    );
    if (!mounted) return;
    hideLoading();
    if (error != null) showError(message: error);
  }

  void _open(ReviewRequestItem request) {
    context.pushNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': request.bookId},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MultiStateBuilder(
              states: [vm.requests, vm.approved],
              builder: (context, _, __) => AdminAppBar(
                title: 'Review requests',
                subtitle: '${vm.waiting} waiting',
                onBack: () => context.pop(),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: brandPrimary,
                onRefresh: vm.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    dimen_18,
                    dimen_4,
                    dimen_18,
                    dimen_24,
                  ),
                  children: [
                    CommandBuilder<List<ReviewRequestItem>>(
                      state: vm.requests,
                      onLoading: (_) {
                        final loaded = vm.lastRequests;
                        if (loaded != null) return _buildContent(loaded);
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: brandPrimary,
                            ),
                          ),
                        );
                      },
                      onError: (_, __) => LoadFailedView(
                        title: 'Could not load the requests',
                        message: vm.loadErrorMessage,
                        onRetry: vm.load,
                      ),
                      builder: (context, requests, _) =>
                          _buildContent(requests ?? const []),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(List<ReviewRequestItem> requests) {
    if (requests.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Text(
          'No requests are waiting.',
          textAlign: TextAlign.center,
          style: footHint,
        ),
      );
    }
    return StateBuilder<Set<String>>(
      state: vm.approved,
      builder: (context, approved, _) => Column(
        children: [
          for (final request in requests)
            ReviewRequestCard(
              request: request,
              isApproved: approved.contains(request.bookId),
              onOpen: () => _open(request),
              onReject: () => _reject(request),
              onApprove: () => _approve(request),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Text(
              "Approve only notes and writing that are clearly the reader's own work.",
              textAlign: TextAlign.center,
              style: footHint,
            ),
          ),
        ],
      ),
    );
  }
}

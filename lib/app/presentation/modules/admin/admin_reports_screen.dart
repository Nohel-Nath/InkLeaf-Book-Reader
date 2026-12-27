import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/model/reported_item.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_reports_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/reported_item_card.dart';
import 'package:inkleaf/app/presentation/shared/widget/confirm_delete_dialog.dart';
import 'package:inkleaf/app/presentation/shared/widget/load_failed_view.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Items readers reported, waiting for the admin's decision.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ScreenState<AdminReportsScreen> {
  late final AdminReportsViewModel vm = factoryViewModel(
    AdminReportsViewModel.new,
  );

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  void _open(ReportedItem item) {
    context.pushNamed(
      AppRoutes.reader.name,
      pathParameters: {'bookId': item.bookId},
    );
  }

  Future<void> _dismiss(ReportedItem item) async {
    showLoading();
    final error = await vm.dismiss(item);
    if (!mounted) return;
    hideLoading();
    if (error != null) showError(message: error);
  }

  Future<void> _remove(ReportedItem item) async {
    final confirmed = await ConfirmDeleteDialog.show(
      context,
      title: 'Remove this item?',
      message: '${item.title} leaves Explore and becomes private again. '
          'Its owner sees the reason in their library.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    showLoading();
    final error = await vm.remove(item);
    if (!mounted) return;
    hideLoading();
    if (error != null) showError(message: error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            StateBuilder<List<ReportedItem>?>(
              state: vm.items,
              builder: (context, _, __) => AdminAppBar(
                title: 'Reports',
                subtitle: '${vm.open} open',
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
                    CommandBuilder<List<ReportedItem>>(
                      state: vm.items,
                      onLoading: (_) {
                        final loaded = vm.lastItems;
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
                        title: 'Could not load the reports',
                        message: vm.loadErrorMessage,
                        onRetry: vm.load,
                      ),
                      builder: (context, items, _) =>
                          _buildContent(items ?? const []),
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

  Widget _buildContent(List<ReportedItem> items) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Text(
          'No reports are open.',
          textAlign: TextAlign.center,
          style: footHint,
        ),
      );
    }
    return Column(
      children: [
        for (final item in items)
          ReportedItemCard(
            item: item,
            onOpen: () => _open(item),
            onDismiss: () => _dismiss(item),
            onRemove: () => _remove(item),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text(
            'Dismiss keeps the item in Explore. Remove makes it private '
            'again.',
            textAlign: TextAlign.center,
            style: footHint,
          ),
        ),
      ],
    );
  }
}

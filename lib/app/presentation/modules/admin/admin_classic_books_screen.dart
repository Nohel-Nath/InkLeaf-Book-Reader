import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_classic_books_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/classic_book_card.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/delete_classic_dialog.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/auth_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_icon_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// The classic books the admin has added, with Edit and Delete for each.
class AdminClassicBooksScreen extends StatefulWidget {
  const AdminClassicBooksScreen({super.key});

  @override
  State<AdminClassicBooksScreen> createState() =>
      _AdminClassicBooksScreenState();
}

class _AdminClassicBooksScreenState
    extends ScreenState<AdminClassicBooksScreen> {
  late final AdminClassicBooksViewModel vm = factoryViewModel(
    AdminClassicBooksViewModel.new,
  );

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  Future<void> _onAddTapped() async {
    await context.pushNamed(AppRoutes.adminAddClassic.name);
    if (mounted) vm.load();
  }

  Future<void> _onEditTapped(ClassicBookEntity book) async {
    final saved = await context.pushNamed<bool>(
      AppRoutes.adminEditClassic.name,
      extra: book,
    );
    if (mounted && saved == true) vm.load();
  }

  Future<void> _onDeleteTapped(ClassicBookEntity book) async {
    final confirmed = await DeleteClassicDialog.show(context, book);
    if (!confirmed || !mounted) return;

    showLoading();
    final error = await vm.delete(book);
    if (!mounted) return;
    hideLoading();

    if (error != null) {
      showError(message: error);
      return;
    }
    vm.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            StateBuilder<List<ClassicBookEntity>?>(
              state: vm.books,
              builder: (context, books, _) {
                final count = books?.length;
                return AdminAppBar(
                  title: 'Classic books',
                  subtitle: count == null
                      ? 'Added to Explore'
                      : '$count added to Explore',
                  onBack: () => context.pop(),
                  trailing: CircleIconButton(
                    icon: StrokeIcons.upload,
                    semanticLabel: 'Add a classic book',
                    onPressed: _onAddTapped,
                  ),
                );
              },
            ),
            Expanded(
              child: CommandBuilder<List<ClassicBookEntity>>(
                state: vm.books,
                onLoading: (_) => const Center(
                  child: CircularProgressIndicator(color: brandPrimary),
                ),
                onError: (_, __) => _MessageView(
                  icon: StrokeIcons.flag,
                  title: 'Could not load the books',
                  message: vm.loadErrorMessage,
                  actionLabel: 'Try again',
                  onAction: vm.load,
                ),
                builder: (context, books, _) {
                  if (books == null || books.isEmpty) {
                    return _MessageView(
                      icon: StrokeIcons.library,
                      title: 'No classic books yet',
                      message:
                          'Add a free classic and it goes live in Explore for '
                          'every reader.',
                      actionLabel: 'Add a classic book',
                      onAction: _onAddTapped,
                    );
                  }
                  return RefreshIndicator(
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
                        for (final book in books)
                          ClassicBookCard(
                            book: book,
                            onEdit: () => _onEditTapped(book),
                            onDelete: () => _onDeleteTapped(book),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered icon, title, message and one button, for the empty and error
/// states.
class _MessageView extends StatelessWidget {
  final StrokeIcons icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: dimen_30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: dimen_62,
              height: dimen_62,
              decoration: BoxDecoration(
                color: brandSoft,
                borderRadius: BorderRadius.circular(dimen_20),
              ),
              child: Center(
                child: StrokeIcon(icon, size: dimen_28, color: brandPrimary),
              ),
            ),
            const SizedBox(height: dimen_20),
            Text(title, textAlign: TextAlign.center, style: dialogTitle),
            const SizedBox(height: dimen_8),
            Text(message, textAlign: TextAlign.center, style: dialogBody),
            const SizedBox(height: dimen_24),
            AuthButton(label: actionLabel, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}

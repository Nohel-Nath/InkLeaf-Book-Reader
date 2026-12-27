import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/shared/widget/success/success_view.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Confirmation shown after a classic book is published to Explore.
class AdminAddedScreen extends StatefulWidget {
  /// Title of the book that was just published.
  final String bookTitle;

  const AdminAddedScreen({required this.bookTitle, super.key});

  @override
  State<AdminAddedScreen> createState() => _AdminAddedScreenState();
}

class _AdminAddedScreenState extends ScreenState<AdminAddedScreen> {
  @override
  Widget build(BuildContext context) {
    return SuccessView(
      title: 'Added to Explore',
      message:
          '${widget.bookTitle} is now live as a free classic for every reader.',
      redirectDestination: 'Admin',
      onCountdownComplete: () => context.goNamed(AppRoutes.adminHome.name),
    );
  }
}

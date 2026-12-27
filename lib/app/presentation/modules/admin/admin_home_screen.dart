import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/admin/view_model/admin_home_view_model.dart';
import 'package:inkleaf/app/presentation/modules/admin/widget/admin_app_bar.dart';
import 'package:inkleaf/app/presentation/shared/widget/auth/circle_icon_button.dart';
import 'package:inkleaf/app/presentation/shared/widget/stroke_icon/stroke_icon.dart';
import 'package:inkleaf/app/presentation/styles/colors.dart';
import 'package:inkleaf/app/presentation/styles/dimens.dart';
import 'package:inkleaf/app/presentation/styles/text_styles.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Landing screen for admin accounts. Admins use the same app and the same
/// Log in screen as everyone else; after login the role decides whether this
/// or Home opens.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ScreenState<AdminHomeScreen> {
  late final AdminHomeViewModel vm = factoryViewModel(AdminHomeViewModel.new);

  @override
  void initState() {
    super.initState();
    _ensureAdmin();
    vm.loadLiveClassics();
    vm.loadWaitingRequests();
    vm.loadOpenReports();
    vm.loadLiveNotes();
  }

  /// Opens the review requests, then refreshes the numbers in case some were
  /// decided there.
  Future<void> _onReviewTapped() async {
    await context.pushNamed(AppRoutes.adminReview.name);
    if (!mounted) return;
    vm.loadWaitingRequests();
    vm.loadLiveNotes();
  }

  /// Opens the reports, then refreshes the numbers in case items were
  /// removed there.
  Future<void> _onReportsTapped() async {
    await context.pushNamed(AppRoutes.adminReports.name);
    if (!mounted) return;
    vm.loadOpenReports();
    vm.loadLiveNotes();
    vm.loadLiveClassics();
  }

  /// Sends anyone who is not an admin to Home, whatever route brought them.
  Future<void> _ensureAdmin() async {
    final isAdmin = await vm.isAdmin();
    if (!mounted || isAdmin) return;
    context.goNamed(AppRoutes.home.name);
  }

  /// Opens the list of classic books, then refreshes the count in case a
  /// book was deleted there.
  Future<void> _onClassicsTapped() async {
    await context.pushNamed(AppRoutes.adminClassics.name);
    if (mounted) vm.loadLiveClassics();
  }

  Future<void> _onLogOutTapped() async {
    final error = await vm.logOut();
    if (!mounted) return;
    if (error == null) {
      context.goNamed(AppRoutes.login.name);
    } else {
      showError(message: error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            AdminAppBar(
              title: 'Admin',
              subtitle: vm.email,
              trailing: CircleIconButton(
                icon: StrokeIcons.logout,
                semanticLabel: 'Log out',
                onPressed: _onLogOutTapped,
              ),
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
                    const _AdminBanner(),
                    StateBuilder<int?>(
                      state: vm.waitingRequests,
                      builder: (context, waiting, _) => _AdminCard(
                        icon: StrokeIcons.shield,
                        title: 'Review requests',
                        subtitle: "Readers' notes waiting for approval",
                        count: waiting == null || waiting == 0 ? null : waiting,
                        onTap: _onReviewTapped,
                      ),
                    ),
                    _AdminCard(
                      icon: StrokeIcons.upload,
                      title: 'Add a classic book',
                      subtitle: 'Copyright-free books for Explore',
                      onTap: () =>
                          context.pushNamed(AppRoutes.adminAddClassic.name),
                    ),
                    StateBuilder<int?>(
                      state: vm.openReports,
                      builder: (context, open, _) => _AdminCard(
                        icon: StrokeIcons.flag,
                        title: 'Reports',
                        subtitle: 'Items readers have reported',
                        count: open == null || open == 0 ? null : open,
                        isDanger: true,
                        onTap: _onReportsTapped,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(6, 22, 6, 8),
                      child: Text('Live in Explore', style: groupLabel),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: StateBuilder<int?>(
                            state: vm.liveClassics,
                            builder: (context, count, _) => _StatCard(
                              value: count?.toString() ?? '-',
                              label:
                                  count == 1 ? 'Classic book' : 'Classic books',
                              onTap: _onClassicsTapped,
                            ),
                          ),
                        ),
                        const SizedBox(width: dimen_12),
                        Expanded(
                          child: StateBuilder<int?>(
                            state: vm.liveNotes,
                            builder: (context, count, _) => _StatCard(
                              value: count?.toString() ?? '-',
                              label: "Readers' notes",
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: dimen_24),
                    _ReaderButton(
                      onPressed: () => context.goNamed(AppRoutes.home.name),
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
}

class _AdminBanner extends StatelessWidget {
  const _AdminBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: dimen_16,
        vertical: dimen_14,
      ),
      decoration: BoxDecoration(
        color: brandSoft,
        borderRadius: BorderRadius.circular(dimen_18),
      ),
      child: const Row(
        children: [
          StrokeIcon(StrokeIcons.shield, size: dimen_19, color: brandPrimary),
          SizedBox(width: dimen_12),
          Expanded(
            child: Text("You're signed in as admin", style: softBannerText),
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  final StrokeIcons icon;
  final String title;
  final String subtitle;
  final bool isDanger;

  /// Red count badge in place of the chevron, e.g. requests waiting.
  final int? count;
  final VoidCallback? onTap;

  const _AdminCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isDanger = false,
    this.count,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: dimen_12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(dimen_18),
            child: Row(
              children: [
                Container(
                  width: dimen_50,
                  height: dimen_50,
                  decoration: BoxDecoration(
                    color: isDanger ? dangerSoft : brandSoft,
                    borderRadius: BorderRadius.circular(dimen_16),
                  ),
                  child: Center(
                    child: StrokeIcon(
                      icon,
                      size: isDanger ? dimen_22 : 24,
                      color: isDanger ? dangerColor : brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: cardTitle),
                      const SizedBox(height: dimen_2),
                      Text(subtitle, style: fieldHint),
                    ],
                  ),
                ),
                const SizedBox(width: dimen_8),
                if (count != null)
                  Container(
                    constraints: const BoxConstraints(minWidth: 30),
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: dimen_9),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dangerColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('$count', style: countBadge),
                  )
                else
                  const StrokeIcon(
                    StrokeIcons.chevronRight,
                    size: dimen_18,
                    color: inkTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  /// When set, the card can be tapped and shows a chevron.
  final VoidCallback? onTap;

  const _StatCard({required this.value, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withValues(alpha: 0.2),
            offset: const Offset(0, 4),
            blurRadius: 14,
            spreadRadius: -6,
          ),
        ],
      ),
      child: Material(
        color: surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: dimen_16,
              vertical: dimen_14,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value, style: statNumber),
                      Text(label, style: statLabel),
                    ],
                  ),
                ),
                if (onTap != null)
                  const StrokeIcon(
                    StrokeIcons.chevronRight,
                    size: dimen_18,
                    color: inkTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _ReaderButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: brandSoft,
      borderRadius: BorderRadius.circular(dimen_18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: const SizedBox(
          height: dimen_54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StrokeIcon(StrokeIcons.openBook, size: 20, color: brandPrimary),
              SizedBox(width: dimen_8),
              Text('Open the app as a reader', style: softButtonLabel),
            ],
          ),
        ),
      ),
    );
  }
}

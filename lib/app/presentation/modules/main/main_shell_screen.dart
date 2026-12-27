import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/base/screen_state.dart';
import 'package:inkleaf/app/presentation/modules/explore/explore_screen.dart';
import 'package:inkleaf/app/presentation/modules/home/home_screen.dart';
import 'package:inkleaf/app/presentation/modules/library/library_screen.dart';
import 'package:inkleaf/app/presentation/modules/main/view_model/main_shell_view_model.dart';
import 'package:inkleaf/app/presentation/modules/main/widget/bottom_nav_bar.dart';
import 'package:inkleaf/app/presentation/modules/profile/profile_screen.dart';
import 'package:inkleaf/app/presentation/styles/system_ui.dart';

/// The signed-in app: the four main tabs with the floating bottom bar.
/// Every tab keeps its own state while another one is showing.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ScreenState<MainShellScreen> {
  late final MainShellViewModel vm = factoryViewModel(MainShellViewModel.new);

  late final List<Widget> _tabs = [
    HomeScreen(onOpenTab: vm.select, selectedTab: vm.selectedTab),
    LibraryScreen(onOpenTab: vm.select, selectedTab: vm.selectedTab),
    ExploreScreen(selectedTab: vm.selectedTab),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return StateBuilder<NavTab>(
      state: vm.selectedTab,
      builder: (context, selected, _) {
        // Back on any other tab goes to Home first; only Home leaves the app.
        return PopScope(
          canPop: selected == NavTab.home,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) vm.select(NavTab.home);
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: lightScreenOverlay,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              // The bar floats over the page instead of taking its own
              // strip. Each tab adds the bar's height to its bottom padding
              // (it is part of MediaQuery's bottom padding here), so the
              // last item can still scroll clear of it.
              extendBody: true,
              body: SafeArea(
                bottom: false,
                child: IndexedStack(
                  index: selected.index,
                  children: _tabs,
                ),
              ),
              bottomNavigationBar: BottomNavBar(
                selected: selected,
                onSelected: vm.select,
              ),
            ),
          ),
        );
      },
    );
  }
}

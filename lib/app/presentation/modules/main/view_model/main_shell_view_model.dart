import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/presentation/modules/main/widget/bottom_nav_bar.dart';

class MainShellViewModel extends ViewModel {
  /// The tab currently showing.
  late final MutableState<NavTab> selectedTab =
      createMutableState<NavTab>(initialValue: NavTab.home);

  void select(NavTab tab) {
    selectedTab.value = tab;
  }
}

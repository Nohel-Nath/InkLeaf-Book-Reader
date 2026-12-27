import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/use_case/check_session_use_case.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'package:inkleaf/app/routes/post_auth_route.dart';

class SplashViewModel extends ViewModel {
  final CheckSessionUseCase _checkSession = getIt<CheckSessionUseCase>();

  /// Name of the route to open once the splash is done: the user's home if
  /// they are still signed in, otherwise Login.
  Future<String> resolveStartRouteName() async {
    if (!_checkSession()) return AppRoutes.login.name;
    return resolvePostAuthRouteName();
  }
}

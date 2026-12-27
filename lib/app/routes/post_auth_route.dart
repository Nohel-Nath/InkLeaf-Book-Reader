import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/use_case/get_user_role_use_case.dart';
import 'package:inkleaf/app/routes/app_routes.dart';

/// Where a signed-in user should land: Admin home for an admin account,
/// Home for everyone else. If the role cannot be read, fall back to Home;
/// what a user may actually do is enforced by the database, not by this screen.
Future<String> resolvePostAuthRouteName() async {
  final result = await getIt<GetUserRoleUseCase>().call();
  final isAdmin = switch (result) {
    Ok(value: final role) => role == UserRole.admin,
    Error() => false,
  };
  return isAdmin ? AppRoutes.adminHome.name : AppRoutes.home.name;
}

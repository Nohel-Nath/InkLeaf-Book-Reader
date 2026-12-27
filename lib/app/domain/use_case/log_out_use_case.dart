import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

/// Logs the user out of this device.
///
/// The user counts as logged out as soon as their session is gone from the
/// phone, even if telling the server failed (for example with no internet):
/// the server-side session simply expires on its own. It only reports a
/// failure when the user is still logged in afterwards.
class LogOutUseCase extends NoParamUseCase<void> {
  final AuthRepository _repository;

  const LogOutUseCase(this._repository);

  @override
  Future<Result<void>> call() async {
    final result = await _repository.logout();
    if (!_repository.hasSession()) return const Result.ok(null);
    return result;
  }
}

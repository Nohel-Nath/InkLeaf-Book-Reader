import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/auth/auth_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _dataSource;

  AuthRepositoryImpl(this._dataSource);

  @override
  Future<Result<void>> register({
    required String email,
    required String password,
  }) {
    return _run(
      () => _dataSource.register(email: email, password: password),
    );
  }

  @override
  Future<Result<void>> login({
    required String email,
    required String password,
  }) {
    return _run(() => _dataSource.login(email: email, password: password));
  }

  @override
  Future<Result<void>> verifyOtp({
    required String email,
    required String token,
  }) {
    return _run(() => _dataSource.verifyOtp(email: email, token: token));
  }

  @override
  Future<Result<void>> resendOtp({required String email}) {
    return _run(() => _dataSource.resendOtp(email: email));
  }

  @override
  Future<Result<void>> sendForgotPasswordOtp({required String email}) {
    return _run(() => _dataSource.sendForgotPasswordOtp(email: email));
  }

  @override
  Future<Result<void>> verifyForgotPasswordOtp({
    required String email,
    required String token,
  }) {
    return _run(
      () => _dataSource.verifyForgotPasswordOtp(email: email, token: token),
    );
  }

  @override
  Future<Result<void>> resetPassword({required String newPassword}) {
    return _run(() => _dataSource.resetPassword(newPassword: newPassword));
  }

  @override
  Future<Result<void>> logout() => _run(_dataSource.logout);

  @override
  Future<Result<void>> verifyPassword({required String password}) {
    return _run(() => _dataSource.verifyPassword(password: password));
  }

  @override
  Future<Result<void>> deleteAccount() => _run(_dataSource.deleteAccount);

  @override
  bool hasSession() => _dataSource.hasSession();

  @override
  AuthEntity? getCurrentUser() => _dataSource.getCurrentUser();

  @override
  Future<Result<UserRole>> getUserRole() => _run(_dataSource.getUserRole);

  Future<Result<T>> _run<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e, st) {
      return Result.error(e, st);
    }
  }
}

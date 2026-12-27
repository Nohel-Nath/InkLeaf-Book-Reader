import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';

abstract class AuthRemoteDataSource {
  Future<void> register({
    required String email,
    required String password,
  });

  Future<void> login({
    required String email,
    required String password,
  });

  Future<void> verifyOtp({
    required String email,
    required String token,
  });

  Future<void> resendOtp({
    required String email,
  });

  Future<void> sendForgotPasswordOtp({
    required String email,
  });

  Future<void> verifyForgotPasswordOtp({
    required String email,
    required String token,
  });

  Future<void> resetPassword({
    required String newPassword,
  });

  Future<void> logout();

  /// Checks [password] against the signed-in account with Supabase.
  Future<void> verifyPassword({required String password});

  /// Deletes the signed-in account and all of its data, then ends the local
  /// session.
  Future<void> deleteAccount();

  bool hasSession();

  AuthEntity? getCurrentUser();

  Future<UserRole> getUserRole();
}

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';

abstract class AuthRepository {
  Future<Result<void>> register({
    required String email,
    required String password,
  });

  Future<Result<void>> login({
    required String email,
    required String password,
  });

  Future<Result<void>> verifyOtp({
    required String email,
    required String token,
  });

  Future<Result<void>> resendOtp({
    required String email,
  });

  Future<Result<void>> sendForgotPasswordOtp({
    required String email,
  });

  Future<Result<void>> verifyForgotPasswordOtp({
    required String email,
    required String token,
  });

  Future<Result<void>> resetPassword({
    required String newPassword,
  });

  Future<Result<void>> logout();

  /// Checks [password] against the signed-in account through Supabase. Ok
  /// only when it is correct.
  Future<Result<void>> verifyPassword({required String password});

  /// Deletes the signed-in account for good, with every book, page, mark,
  /// voice note, bookmark, chat and file that belongs to it.
  Future<Result<void>> deleteAccount();

  /// Whether a saved login session exists on this device.
  bool hasSession();

  /// The signed-in user, or null when nobody is signed in.
  AuthEntity? getCurrentUser();

  /// The signed-in user's role from the `profiles` table.
  Future<Result<UserRole>> getUserRole();
}

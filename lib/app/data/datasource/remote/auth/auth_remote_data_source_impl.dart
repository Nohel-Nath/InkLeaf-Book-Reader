import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:inkleaf/app/core/exceptions/auth_failure.dart';
import 'package:inkleaf/app/data/datasource/remote/auth/auth_remote_data_source.dart';
import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final SupabaseClient _client;

  AuthRemoteDataSourceImpl(this._client);

  @override
  Future<void> register({
    required String email,
    required String password,
  }) {
    return _guard('register', () async {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
      );
      // With email confirmation on, Supabase answers a signup for an
      // already-confirmed email with a user that has no identities, instead
      // of an error. Surface it as a proper failure.
      if (response.user?.identities?.isEmpty == true) {
        throw const AuthFailure(AuthFailureType.emailAlreadyRegistered);
      }
    });
  }

  @override
  Future<void> login({
    required String email,
    required String password,
  }) {
    return _guard('login', () async {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.session == null || response.user == null) {
        throw const AuthFailure(AuthFailureType.invalidCredentials);
      }
    });
  }

  @override
  Future<void> verifyOtp({
    required String email,
    required String token,
  }) {
    return _guard('verifyOtp', () async {
      await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.signup,
      );
    });
  }

  @override
  Future<void> resendOtp({required String email}) {
    return _guard('resendOtp', () async {
      await _client.auth.resend(type: OtpType.signup, email: email);
    });
  }

  // The reset code is sent with resetPasswordForEmail (the "Reset Password"
  // email template, which must contain {{ .Token }}) and checked with the
  // recovery type. Verifying it signs the user in, which is what allows the
  // new password to be saved afterwards. Supabase does not say whether the
  // email has an account, so an unknown email simply never receives a code.
  @override
  Future<void> sendForgotPasswordOtp({required String email}) {
    return _guard('sendForgotPasswordOtp', () async {
      await _client.auth.resetPasswordForEmail(email);
    });
  }

  @override
  Future<void> verifyForgotPasswordOtp({
    required String email,
    required String token,
  }) {
    return _guard('verifyForgotPasswordOtp', () async {
      await _client.auth.verifyOTP(
        email: email,
        token: token,
        type: OtpType.recovery,
      );
    });
  }

  @override
  Future<void> resetPassword({required String newPassword}) {
    return _guard('resetPassword', () async {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
      // The reset code signed the user in. End that session so the app
      // returns to Login and the new password is used to sign in.
      await _client.auth.signOut();
    });
  }

  @override
  Future<void> logout() {
    return _guard('logout', () async {
      await _client.auth.signOut();
    });
  }

  // Supabase has no "check password" call, so the password is checked by
  // signing in again with the signed-in account's own email. It is the same
  // user, so the session just refreshes and nothing else in the app changes.
  @override
  Future<void> verifyPassword({required String password}) {
    return _guard('verifyPassword', () async {
      final email = _client.auth.currentUser?.email;
      if (email == null || email.isEmpty) {
        throw const AuthFailure(AuthFailureType.notSignedIn);
      }
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.session == null || response.user == null) {
        throw const AuthFailure(AuthFailureType.invalidCredentials);
      }
    });
  }

  // Deleting a login needs the service role key, so the work is done by the
  // delete-account Edge Function (supabase/functions/delete-account). It finds
  // the account from the session token it is sent with.
  @override
  Future<void> deleteAccount() {
    return _guard('deleteAccount', () async {
      if (_client.auth.currentSession == null) {
        throw const AuthFailure(AuthFailureType.notSignedIn);
      }
      try {
        await _client.functions
            .invoke('delete-account')
            .timeout(const Duration(seconds: 60));
      } on FunctionException catch (e) {
        debugPrint(
          '[Auth] deleteAccount: FunctionException status=${e.status} '
          'details=${e.details}',
        );
        final details = e.details;
        final code = details is Map ? details['error'] : null;
        if (e.status == 401) {
          throw const AuthFailure(AuthFailureType.notSignedIn);
        }
        if (code == 'admin_cannot_delete') {
          throw const AuthFailure(AuthFailureType.adminCannotDelete);
        }
        throw const AuthFailure(AuthFailureType.deleteFailed);
      } on TimeoutException {
        throw const AuthFailure(AuthFailureType.network);
      }
      // The login no longer exists on the server, so the session on this
      // phone is cleared without asking the server to end it.
      try {
        await _client.auth.signOut(scope: SignOutScope.local);
      } catch (e) {
        debugPrint('[Auth] deleteAccount: local sign out failed: $e');
      }
    });
  }

  @override
  bool hasSession() => _client.auth.currentSession != null;

  @override
  AuthEntity? getCurrentUser() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return AuthEntity(id: user.id, email: user.email ?? '');
  }

  @override
  Future<UserRole> getUserRole() {
    return _guard('getUserRole', () async {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw const AuthFailure(AuthFailureType.notSignedIn);
      }
      final row = await _client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();
      return UserRole.fromName(row?['role'] as String?);
    });
  }

  /// Runs [run] and turns Supabase and network errors into [AuthFailure],
  /// logging what really happened so a failure can be diagnosed in debug.
  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    debugPrint('[Auth] $action: start');
    final watch = Stopwatch()..start();
    try {
      final result = await run();
      // For emails this is how long Supabase took to hand the message to the
      // SMTP provider; delivery to the inbox happens after this.
      debugPrint('[Auth] $action: ok in ${watch.elapsedMilliseconds} ms');
      return result;
    } on AuthFailure catch (e) {
      debugPrint(
        '[Auth] $action: failed with ${e.type} after ${watch.elapsedMilliseconds} ms',
      );
      rethrow;
    } on AuthRetryableFetchException catch (e) {
      debugPrint(
        '[Auth] $action: AuthRetryableFetchException after '
        '${watch.elapsedMilliseconds} ms status=${e.statusCode} message=${e.message}',
      );
      // With a status code the server did answer, with a 5xx error. Without
      // one the request never got through, which is a connection problem.
      throw AuthFailure(
        e.statusCode == null
            ? AuthFailureType.network
            : AuthFailureType.serverError,
      );
    } on AuthException catch (e) {
      debugPrint(
        '[Auth] $action: AuthException after ${watch.elapsedMilliseconds} ms '
        'status=${e.statusCode} code=${e.code} message=${e.message}',
      );
      throw _mapAuthException(e);
    } on SocketException catch (e) {
      debugPrint('[Auth] $action: SocketException ${e.message}');
      throw const AuthFailure(AuthFailureType.network);
    } on PostgrestException catch (e) {
      debugPrint(
        '[Auth] $action: PostgrestException '
        'code=${e.code} message=${e.message} details=${e.details}',
      );
      throw const AuthFailure(AuthFailureType.unknown);
    } on Exception catch (e, st) {
      debugPrint('[Auth] $action: unexpected ${e.runtimeType}: $e\n$st');
      throw const AuthFailure(AuthFailureType.unknown);
    }
  }

  AuthFailure _mapAuthException(AuthException e) {
    switch (e.code) {
      case 'invalid_credentials':
        return const AuthFailure(AuthFailureType.invalidCredentials);
      case 'email_not_confirmed':
        return const AuthFailure(AuthFailureType.emailNotConfirmed);
      case 'user_already_exists':
      case 'email_exists':
        return const AuthFailure(AuthFailureType.emailAlreadyRegistered);
      // Supabase answers a wrong code with the same error as an expired one.
      case 'otp_expired':
        return const AuthFailure(AuthFailureType.invalidOrExpiredCode);
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return const AuthFailure(AuthFailureType.rateLimited);
      case 'same_password':
        return const AuthFailure(AuthFailureType.samePassword);
      case 'weak_password':
        return const AuthFailure(AuthFailureType.weakPassword);
    }

    final message = e.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return const AuthFailure(AuthFailureType.invalidCredentials);
    }
    if (message.contains('email not confirmed')) {
      return const AuthFailure(AuthFailureType.emailNotConfirmed);
    }
    if (message.contains('token has expired or is invalid')) {
      return const AuthFailure(AuthFailureType.invalidOrExpiredCode);
    }
    return const AuthFailure(AuthFailureType.unknown);
  }
}

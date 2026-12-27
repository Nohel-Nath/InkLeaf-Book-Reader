import 'package:smart_book_reader/smart_book_reader.dart';

enum AuthFailureType {
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyRegistered,
  invalidOrExpiredCode,
  rateLimited,
  samePassword,
  weakPassword,
  notSignedIn,
  adminCannotDelete,
  deleteFailed,
  network,
  serverError,
  unknown,
}

/// A sign-in, verification or password problem, already classified so the
/// presentation layer can pick a clear message without knowing about Supabase.
class AuthFailure extends BaseException {
  final AuthFailureType type;

  const AuthFailure(this.type, {super.title, super.message});

  @override
  String toString() => 'AuthFailure: $type';
}

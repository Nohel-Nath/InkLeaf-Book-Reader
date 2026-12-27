import 'package:inkleaf/app/domain/repository/auth_repository.dart';

/// Whether the user is still signed in from a previous visit.
class CheckSessionUseCase {
  final AuthRepository _repository;

  const CheckSessionUseCase(this._repository);

  bool call() => _repository.hasSession();
}

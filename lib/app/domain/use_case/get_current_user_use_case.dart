import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class GetCurrentUserUseCase {
  final AuthRepository _repository;

  const GetCurrentUserUseCase(this._repository);

  AuthEntity? call() => _repository.getCurrentUser();
}

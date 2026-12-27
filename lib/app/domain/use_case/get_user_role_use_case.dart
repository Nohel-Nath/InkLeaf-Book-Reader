import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';

class GetUserRoleUseCase extends NoParamUseCase<UserRole> {
  final AuthRepository _repository;

  const GetUserRoleUseCase(this._repository);

  @override
  Future<Result<UserRole>> call() => _repository.getUserRole();
}

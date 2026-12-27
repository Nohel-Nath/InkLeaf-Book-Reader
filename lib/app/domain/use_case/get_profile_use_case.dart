import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';

class GetProfileUseCase extends NoParamUseCase<ProfileEntity> {
  final ProfileRepository _repository;

  const GetProfileUseCase(this._repository);

  @override
  Future<Result<ProfileEntity>> call() => _repository.getProfile();
}

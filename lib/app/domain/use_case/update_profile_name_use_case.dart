import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/domain/entities/profile_entity.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';
import 'package:inkleaf/app/utils/name_formatter.dart';
import 'package:inkleaf/app/utils/validators.dart';

/// Saves the user's name. The name is cleaned up (spaces trimmed, first letter
/// capitalised) and checked here, so every caller saves it the same way.
class UpdateProfileNameUseCase {
  final ProfileRepository _repository;

  const UpdateProfileNameUseCase(this._repository);

  Future<Result<ProfileEntity>> call({required String name}) async {
    final normalized = NameFormatter.normalize(name);

    final problem = Validators.name(normalized);
    if (problem != null) {
      return Result.error(
        ProfileFailure(ProfileFailureType.invalidName, message: problem),
      );
    }

    return _repository.updateName(name: normalized);
  }
}

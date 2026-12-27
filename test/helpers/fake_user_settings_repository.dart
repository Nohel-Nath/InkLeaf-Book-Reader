import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';

/// An in-memory [UserSettingsRepository] so tests never touch Supabase.
class FakeUserSettingsRepository implements UserSettingsRepository {
  /// The mode currently "stored".
  ReadingMode mode = ReadingMode.swipe;

  /// When set, saving fails with this instead of succeeding.
  Exception? saveFailure;

  /// Every mode that reached the repository, in order.
  final List<ReadingMode> saved = [];

  @override
  Future<Result<ReadingMode>> getReadingMode() async => Result.ok(mode);

  @override
  Future<Result<void>> setReadingMode(ReadingMode value) async {
    saved.add(value);
    final failure = saveFailure;
    if (failure != null) return Result.error(failure);
    mode = value;
    return const Result.ok(null);
  }
}
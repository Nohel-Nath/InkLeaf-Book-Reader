import 'package:inkleaf/app/domain/entities/reading_mode.dart';

abstract class UserSettingsRemoteDataSource {
  Future<ReadingMode> getReadingMode();

  Future<void> setReadingMode(ReadingMode mode);
}
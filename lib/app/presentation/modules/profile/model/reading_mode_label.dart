import 'package:inkleaf/app/domain/entities/reading_mode.dart';

/// The words the Profile switch shows for each [ReadingMode].
extension ReadingModeLabel on ReadingMode {
  String get label => switch (this) {
        ReadingMode.swipe => 'Swipe',
        ReadingMode.scroll => 'Scroll',
      };
}

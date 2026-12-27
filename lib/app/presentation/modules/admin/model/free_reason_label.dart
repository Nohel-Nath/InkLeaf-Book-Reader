import 'package:inkleaf/app/domain/entities/free_reason.dart';

/// The wording of each [FreeReason] on the Add a classic book screen.
extension FreeReasonLabel on FreeReason {
  String get label => switch (this) {
        FreeReason.authorDied => 'The author died more than 60 years ago',
        FreeReason.openLicence => 'It has an open licence',
        FreeReason.permission => 'The author or publisher gave permission',
      };

  String? get caption => switch (this) {
        FreeReason.authorDied => 'Copyright has ended in Bangladesh',
        FreeReason.openLicence => 'For example Creative Commons',
        FreeReason.permission => null,
      };
}

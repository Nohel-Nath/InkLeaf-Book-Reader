import 'package:flutter_test/flutter_test.dart';
import 'package:inkleaf/app/core/exceptions/profile_failure.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/reading_mode.dart';
import 'package:inkleaf/app/presentation/modules/profile/view_model/profile_view_model.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_user_settings_repository.dart';

void main() {
  test('a stored value is read back as its mode, anything else as Swipe', () {
    expect(ReadingMode.fromValue('swipe'), ReadingMode.swipe);
    expect(ReadingMode.fromValue('scroll'), ReadingMode.scroll);
    expect(ReadingMode.fromValue(null), ReadingMode.swipe);
    expect(ReadingMode.fromValue('anything'), ReadingMode.swipe);
  });

  group('ProfileViewModel reading mode', () {
    late FakeUserSettingsRepository settings;
    late ProfileViewModel vm;

    setUp(() async {
      settings = FakeUserSettingsRepository();
      await setUpDiWithFakeAuth(
        FakeAuthRepository()..session = true,
        settings: settings,
      );
      vm = ProfileViewModel();
    });

    tearDown(() async {
      vm.dispose();
      await getIt.reset();
    });

    test('starts on Swipe and loads the saved mode', () async {
      expect(vm.readingMode.value, ReadingMode.swipe);

      settings.mode = ReadingMode.scroll;
      await vm.loadReadingMode();

      expect(vm.readingMode.value, ReadingMode.scroll);
    });

    test('choosing a mode shows it and saves it', () async {
      final error = await vm.selectReadingMode(ReadingMode.scroll);

      expect(error, isNull);
      expect(vm.readingMode.value, ReadingMode.scroll);
      expect(settings.saved, [ReadingMode.scroll]);
    });

    test('choosing the mode already shown saves nothing', () async {
      await vm.selectReadingMode(ReadingMode.swipe);

      expect(settings.saved, isEmpty);
    });

    test('a failed save goes back and gives a message', () async {
      settings.saveFailure = const ProfileFailure(ProfileFailureType.network);

      final error = await vm.selectReadingMode(ReadingMode.scroll);

      expect(vm.readingMode.value, ReadingMode.swipe);
      expect(error, contains('internet'));
    });
  });
}
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/camera_service.dart';
import 'package:inkleaf/app/core/services/crop_service.dart';
import 'package:inkleaf/app/di/initializer/di_initializer.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/auth_entity.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';
import 'package:inkleaf/app/routes/app_router.dart';
import 'package:inkleaf/app/routes/app_routes.dart';
import 'fake_book_repository.dart';
import 'fake_classic_book_repository.dart';
import 'fake_image_services.dart';
import 'fake_profile_repository.dart';
import 'fake_explore_repository.dart';
import 'fake_report_repository.dart';
import 'fake_review_repository.dart';
import 'fake_user_settings_repository.dart';

/// An in-memory [AuthRepository] so tests never touch Supabase.
class FakeAuthRepository implements AuthRepository {
  bool session = false;
  Result<UserRole> roleResult = const Result.ok(UserRole.user);
  Result<void> loginResult = const Result.ok(null);
  Result<void> registerResult = const Result.ok(null);
  Result<void> verifyResult = const Result.ok(null);
  Result<void> sendResetResult = const Result.ok(null);
  Result<void> resetResult = const Result.ok(null);
  Result<void> logoutResult = const Result.ok(null);

  /// When set, verifying a code waits for this instead of answering at once.
  Future<Result<void>>? verifyFuture;

  /// When false, a logout leaves the session in place, which lets a test
  /// simulate a logout that did not work at all.
  bool logoutClearsSession = true;

  int resendCalls = 0;
  int logoutCalls = 0;
  String? lastEmail;

  @override
  Future<Result<void>> register({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    return registerResult;
  }

  @override
  Future<Result<void>> login({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    return loginResult;
  }

  @override
  Future<Result<void>> verifyOtp({
    required String email,
    required String token,
  }) async {
    final pending = verifyFuture;
    if (pending != null) return pending;
    return verifyResult;
  }

  @override
  Future<Result<void>> resendOtp({required String email}) async {
    resendCalls++;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> sendForgotPasswordOtp({required String email}) async {
    return sendResetResult;
  }

  @override
  Future<Result<void>> verifyForgotPasswordOtp({
    required String email,
    required String token,
  }) async {
    return verifyResult;
  }

  @override
  Future<Result<void>> resetPassword({required String newPassword}) async {
    return resetResult;
  }

  Result<void> deleteAccountResult = const Result.ok(null);
  int deleteAccountCalls = 0;

  @override
  Future<Result<void>> deleteAccount() async {
    deleteAccountCalls++;
    if (deleteAccountResult is Ok) session = false;
    return deleteAccountResult;
  }

  @override
  Future<Result<void>> logout() async {
    logoutCalls++;
    if (logoutClearsSession) session = false;
    return logoutResult;
  }

  /// What checking the account password answers, and the passwords asked.
  Result<void> verifyPasswordResult = const Result.ok(null);
  final List<String> verifiedPasswords = [];

  @override
  Future<Result<void>> verifyPassword({required String password}) async {
    verifiedPasswords.add(password);
    return verifyPasswordResult;
  }

  @override
  bool hasSession() => session;

  @override
  AuthEntity? getCurrentUser() {
    if (!session) return null;
    return const AuthEntity(id: 'user-1', email: 'reader@example.com');
  }

  @override
  Future<Result<UserRole>> getUserRole() async => roleResult;
}

/// Builds the app's DI graph with [fake] standing in for the real auth
/// repository (the use cases pick it up when they are first created).
Future<void> setUpDiWithFakeAuth(
  FakeAuthRepository fake, {
  FakeProfileRepository? profile,
  FakeCameraService? camera,
  FakeCropService? crop,
  FakeBookRepository? books,
  FakeUserSettingsRepository? settings,
}) async {
  // Home shows a spinner that never stops, which would keep pumpAndSettle
  // waiting forever. With reduced motion on, it is drawn still.
  TestWidgetsFlutterBinding.ensureInitialized()
          .platformDispatcher
          .accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  // appRouter is a global, so start every test from the splash screen again.
  appRouter.go(AppRoutes.splash.path);
  await getIt.reset();
  await DiInitializer().init();
  getIt.unregister<AuthRepository>();
  getIt.registerSingleton<AuthRepository>(fake);
  getIt.unregister<ProfileRepository>();
  getIt.registerSingleton<ProfileRepository>(profile ?? FakeProfileRepository());
  getIt.unregister<BookRepository>();
  getIt.registerSingleton<BookRepository>(books ?? FakeBookRepository());
  getIt.unregister<ExploreRepository>();
  getIt.registerSingleton<ExploreRepository>(FakeExploreRepository());
  getIt.unregister<ReportRepository>();
  getIt.registerSingleton<ReportRepository>(FakeReportRepository());
  getIt.unregister<ReviewRepository>();
  getIt.registerSingleton<ReviewRepository>(FakeReviewRepository());
  getIt.unregister<ClassicBookRepository>();
  getIt.registerSingleton<ClassicBookRepository>(FakeClassicBookRepository());
  getIt.unregister<UserSettingsRepository>();
  getIt.registerSingleton<UserSettingsRepository>(
    settings ?? FakeUserSettingsRepository(),
  );
  getIt.unregister<CameraService>();
  getIt.registerSingleton<CameraService>(camera ?? FakeCameraService());
  getIt.unregister<CropService>();
  getIt.registerSingleton<CropService>(crop ?? FakeCropService());
}

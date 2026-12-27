import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/user_role.dart';
import 'package:inkleaf/app/domain/use_case/get_current_user_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_live_classic_count_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_live_notes_count_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_open_reports_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_review_requests_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_user_role_use_case.dart';
import 'package:inkleaf/app/domain/use_case/log_out_use_case.dart';
import 'package:inkleaf/app/utils/auth_failure_message.dart';

class AdminHomeViewModel extends ViewModel {
  final GetCurrentUserUseCase _getCurrentUser = getIt<GetCurrentUserUseCase>();
  final GetUserRoleUseCase _getUserRole = getIt<GetUserRoleUseCase>();
  final LogOutUseCase _logOut = getIt<LogOutUseCase>();
  final GetLiveClassicCountUseCase _getLiveClassicCount =
      getIt<GetLiveClassicCountUseCase>();

  /// Classic books live in Explore. Null until the count has loaded, and
  /// again if it could not be loaded.
  late final MutableState<int?> liveClassics =
      createMutableState<int?>(initialValue: null);

  final GetReviewRequestsUseCase _getReviewRequests =
      getIt<GetReviewRequestsUseCase>();

  /// Sharing requests waiting for a decision. Null until counted, and again
  /// if they could not be loaded.
  late final MutableState<int?> waitingRequests =
      createMutableState<int?>(initialValue: null);

  Future<void> loadWaitingRequests() async {
    final result = await _getReviewRequests();
    waitingRequests.value = switch (result) {
      Ok(:final value) => value.length,
      Error() => null,
    };
  }

  final GetOpenReportsUseCase _getOpenReports = getIt<GetOpenReportsUseCase>();
  final GetLiveNotesCountUseCase _getLiveNotesCount =
      getIt<GetLiveNotesCountUseCase>();

  /// Reported items still open. Null until counted, and again if they could
  /// not be loaded.
  late final MutableState<int?> openReports =
      createMutableState<int?>(initialValue: null);

  /// Readers' notes and writing live in Explore. Null until counted, and
  /// again if they could not be loaded.
  late final MutableState<int?> liveNotes =
      createMutableState<int?>(initialValue: null);

  Future<void> loadOpenReports() async {
    final result = await _getOpenReports();
    openReports.value = switch (result) {
      Ok(:final value) => value.length,
      Error() => null,
    };
  }

  Future<void> loadLiveNotes() async {
    final result = await _getLiveNotesCount();
    liveNotes.value = switch (result) {
      Ok(:final value) => value,
      Error() => null,
    };
  }

  String get email => _getCurrentUser()?.email ?? '';

  Future<void> loadLiveClassics() async {
    final result = await _getLiveClassicCount();
    liveClassics.value = switch (result) {
      Ok(:final value) => value,
      Error() => null,
    };
  }

  /// Checks the role again on arrival, so this screen cannot be reached by
  /// an account that is not an admin (for example by opening the route
  /// directly or after the role was changed).
  Future<bool> isAdmin() async {
    final result = await _getUserRole();
    return switch (result) {
      Ok(value: final role) => role == UserRole.admin,
      Error() => false,
    };
  }

  /// Logs out of this device. Returns null on success, or a message to show
  /// to the user when they are still logged in.
  Future<String?> logOut() async {
    final result = await _logOut();
    return switch (result) {
      Ok() => null,
      Error(:final error) => authErrorMessage(error),
    };
  }
}

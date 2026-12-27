import 'package:flutter/painting.dart';
import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/entities/book_upload_progress.dart';
import 'package:inkleaf/app/domain/use_case/get_current_user_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_profile_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_recent_books_use_case.dart';
import 'package:inkleaf/app/presentation/modules/home/model/book_item.dart';
import 'package:inkleaf/app/utils/book_failure_message.dart';

class HomeViewModel extends ViewModel {
  final GetCurrentUserUseCase _getCurrentUser = getIt<GetCurrentUserUseCase>();
  final GetProfileUseCase _getProfile = getIt<GetProfileUseCase>();
  final GetRecentBooksUseCase _getRecentBooks = getIt<GetRecentBooksUseCase>();
  final BookUploadService _uploads = getIt<BookUploadService>();

  /// The shelf as last loaded. While the books reload (for example when an
  /// upload finishes) the screen keeps showing it instead of a spinner.
  List<BookItem>? lastShelf;

  BookUploadStage? _lastUploadStage;

  /// The books for "Recent uploads". Loading, failure and the loaded list
  /// (empty when there is nothing to show) all come through this state.
  late final CommandState<List<BookItem>> books =
      createCommandState<List<BookItem>>();

  /// The reader's chosen name, or null until they set one.
  late final MutableState<String?> name =
      createMutableState<String?>(initialValue: null);

  /// The reader's profile image, or null to show their initials.
  late final MutableState<ImageProvider?> avatar =
      createMutableState<ImageProvider?>(initialValue: null);

  String get email => _getCurrentUser()?.email ?? '';

  /// What the greeting shows: the name once there is one, otherwise the email.
  String get displayName => name.value ?? email;

  /// One or two capital letters for the avatar.
  String get initials {
    final source = displayName.trim();
    if (source.isEmpty) return '?';
    if (name.value == null) return source.substring(0, 1).toUpperCase();
    final parts = source.split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.substring(0, 1)).join().toUpperCase();
  }

  /// The greeting for the time of day in [now]:
  /// 05:00 morning, 12:00 noon, 15:00 afternoon, 18:00 evening and
  /// 20:00 (dinner time) until 05:00 night.
  String greetingAt(DateTime now) {
    final hour = now.hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 15) return 'Good noon';
    if (hour >= 15 && hour < 18) return 'Good afternoon';
    if (hour >= 18 && hour < 20) return 'Good evening';
    return 'Good night';
  }

  /// The message to show when the books could not be loaded.
  String get loadErrorMessage {
    final error = books.error?.error;
    return error == null
        ? 'Something went wrong. Please try again.'
        : bookErrorMessage(error);
  }

  /// Starts reloading the shelf whenever an upload creates its book or
  /// finishes, so a new book shows up (preparing, then ready) without the
  /// reader having to refresh. Call once; stopped when the view model is
  /// disposed.
  void watchUploads() {
    _uploads.session.addListener(_onUploadChanged);
  }

  void _onUploadChanged() {
    final stage = _uploads.session.value?.progress.stage;
    if (stage == _lastUploadStage) return;
    _lastUploadStage = stage;
    switch (stage) {
      case BookUploadStage.uploading:
      case BookUploadStage.ready:
      case BookUploadStage.failed:
      case BookUploadStage.cancelled:
        load();
      default:
        break;
    }
  }

  @override
  void dispose() {
    _uploads.session.removeListener(_onUploadChanged);
    super.dispose();
  }

  /// Loads (or reloads) the books and the reader's profile.
  Future<void> load() async {
    final profileLoaded = loadProfile();
    await books.executeExact(
      action: () async {
        final result = await _getRecentBooks();
        return switch (result) {
          Ok(:final value) => value.map(BookItem.fromEntity).toList(),
          Error(:final error) => throw error,
        };
      },
      onSuccess: (shelf) => lastShelf = shelf,
    );
    await profileLoaded;
  }

  /// Loads the reader's name and profile image. If they cannot be loaded the
  /// greeting keeps what it had (the email and initials).
  Future<void> loadProfile() async {
    final result = await _getProfile();
    if (result case Ok(:final value)) {
      name.value = value.name;
      final url = value.avatarUrl;
      avatar.value = url == null ? null : NetworkImage(url);
    }
  }
}

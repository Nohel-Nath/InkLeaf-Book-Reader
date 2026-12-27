import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';
import 'package:inkleaf/app/domain/use_case/add_voice_note_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_voice_note_audio_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_voice_notes_use_case.dart';
import 'package:inkleaf/app/domain/use_case/move_voice_note_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_voice_note_use_case.dart';
import 'package:inkleaf/app/presentation/modules/reader/view_model/voice_note_player.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';
import 'package:inkleaf/app/domain/use_case/add_chat_message_use_case.dart';
import 'package:inkleaf/app/domain/use_case/ask_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/create_chat_thread_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_chat_thread_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_chat_messages_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_chat_threads_use_case.dart';
import 'package:inkleaf/app/domain/repository/auth_repository.dart';
import 'package:inkleaf/app/domain/repository/book_file_repository.dart';
import 'package:inkleaf/app/domain/repository/book_repository.dart';
import 'package:inkleaf/app/domain/repository/bookmark_repository.dart';
import 'package:inkleaf/app/domain/repository/book_upload_repository.dart';
import 'package:inkleaf/app/domain/repository/classic_book_repository.dart';
import 'package:inkleaf/app/domain/repository/product_repository.dart';
import 'package:inkleaf/app/domain/repository/profile_repository.dart';
import 'package:inkleaf/app/domain/repository/reader_repository.dart';
import 'package:inkleaf/app/domain/repository/reading_progress_repository.dart';
import 'package:inkleaf/app/domain/repository/user_settings_repository.dart';
import 'package:inkleaf/app/domain/use_case/add_annotation_use_case.dart';
import 'package:inkleaf/app/domain/use_case/add_bookmark_use_case.dart';
import 'package:inkleaf/app/domain/use_case/add_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/check_session_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_cached_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_annotations_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_bookmarks_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_classic_books_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_current_user_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_live_classic_count_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_my_books_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_reading_mode_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_reading_progress_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_recent_books_use_case.dart';
import 'package:inkleaf/app/domain/use_case/open_book_content_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_annotation_use_case.dart';
import 'package:inkleaf/app/domain/use_case/remove_bookmark_use_case.dart';
import 'package:inkleaf/app/domain/use_case/rename_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/save_reading_progress_use_case.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';
import 'package:inkleaf/app/domain/use_case/get_explore_items_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_book_cover_use_case.dart';
import 'package:inkleaf/app/domain/use_case/has_book_cover_use_case.dart';
import 'package:inkleaf/app/domain/use_case/submit_report_use_case.dart';
import 'package:inkleaf/app/domain/use_case/upload_book_cover_use_case.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';
import 'package:inkleaf/app/domain/use_case/get_live_notes_count_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_open_reports_use_case.dart';
import 'package:inkleaf/app/domain/use_case/resolve_report_use_case.dart';
import 'package:inkleaf/app/domain/use_case/decide_review_request_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_review_requests_use_case.dart';
import 'package:inkleaf/app/domain/use_case/set_book_protection_use_case.dart';
import 'package:inkleaf/app/domain/use_case/stop_sharing_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/submit_book_for_review_use_case.dart';
import 'package:inkleaf/app/domain/use_case/set_reading_mode_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_password_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_classic_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/upload_book_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_profile_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_user_role_use_case.dart';
import 'package:inkleaf/app/domain/use_case/login_use_case.dart';
import 'package:inkleaf/app/domain/use_case/delete_account_use_case.dart';
import 'package:inkleaf/app/domain/use_case/log_out_use_case.dart';
import 'package:inkleaf/app/domain/use_case/registration_use_case.dart';
import 'package:inkleaf/app/domain/use_case/resend_otp_use_case.dart';
import 'package:inkleaf/app/domain/use_case/reset_password_use_case.dart';
import 'package:inkleaf/app/domain/use_case/send_forgot_password_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_avatar_use_case.dart';
import 'package:inkleaf/app/domain/use_case/update_profile_name_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_forgot_password_otp_use_case.dart';
import 'package:inkleaf/app/domain/use_case/verify_otp_use_case.dart';
import 'package:inkleaf/app/domain/use_case/get_products_use_case.dart';

class UseCaseInitializer implements Initializer {
  @override
  Future<void> init() async {
    getIt.registerLazySingleton<AddClassicBookUseCase>(
      () => AddClassicBookUseCase(getIt<ClassicBookRepository>()),
    );
    getIt.registerLazySingleton<UploadBookUseCase>(
      () => UploadBookUseCase(getIt<BookUploadRepository>()),
    );
    getIt.registerLazySingleton<RenameBookUseCase>(
      () => RenameBookUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<SubmitBookForReviewUseCase>(
      () => SubmitBookForReviewUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<StopSharingBookUseCase>(
      () => StopSharingBookUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<GetReviewRequestsUseCase>(
      () => GetReviewRequestsUseCase(getIt<ReviewRepository>()),
    );
    getIt.registerLazySingleton<DecideReviewRequestUseCase>(
      () => DecideReviewRequestUseCase(getIt<ReviewRepository>()),
    );
    getIt.registerLazySingleton<GetExploreItemsUseCase>(
      () => GetExploreItemsUseCase(getIt<ExploreRepository>()),
    );
    getIt.registerLazySingleton<UploadBookCoverUseCase>(
      () => UploadBookCoverUseCase(getIt<BookCoverRepository>()),
    );
    getIt.registerLazySingleton<HasBookCoverUseCase>(
      () => HasBookCoverUseCase(getIt<BookCoverRepository>()),
    );
    getIt.registerLazySingleton<GetBookCoverUseCase>(
      () => GetBookCoverUseCase(getIt<BookCoverRepository>()),
    );
    getIt.registerLazySingleton<SubmitReportUseCase>(
      () => SubmitReportUseCase(getIt<ReportRepository>()),
    );
    getIt.registerLazySingleton<GetOpenReportsUseCase>(
      () => GetOpenReportsUseCase(getIt<ReportRepository>()),
    );
    getIt.registerLazySingleton<ResolveReportUseCase>(
      () => ResolveReportUseCase(getIt<ReportRepository>()),
    );
    getIt.registerLazySingleton<GetLiveNotesCountUseCase>(
      () => GetLiveNotesCountUseCase(getIt<ReviewRepository>()),
    );
    getIt.registerLazySingleton<SetBookProtectionUseCase>(
      () => SetBookProtectionUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<VerifyPasswordUseCase>(
      () => VerifyPasswordUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<DeleteBookUseCase>(
      () => DeleteBookUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<GetMyBooksUseCase>(
      () => GetMyBooksUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<GetRecentBooksUseCase>(
      () => GetRecentBooksUseCase(getIt<BookRepository>()),
    );
    getIt.registerLazySingleton<GetClassicBooksUseCase>(
      () => GetClassicBooksUseCase(getIt<ClassicBookRepository>()),
    );
    getIt.registerLazySingleton<UpdateClassicBookUseCase>(
      () => UpdateClassicBookUseCase(getIt<ClassicBookRepository>()),
    );
    getIt.registerLazySingleton<DeleteClassicBookUseCase>(
      () => DeleteClassicBookUseCase(getIt<ClassicBookRepository>()),
    );
    getIt.registerLazySingleton<GetLiveClassicCountUseCase>(
      () => GetLiveClassicCountUseCase(getIt<ClassicBookRepository>()),
    );
    getIt.registerLazySingleton<CheckSessionUseCase>(
      () => CheckSessionUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<GetCurrentUserUseCase>(
      () => GetCurrentUserUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<GetUserRoleUseCase>(
      () => GetUserRoleUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<LoginUseCase>(
      () => LoginUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<DeleteAccountUseCase>(
      () => DeleteAccountUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<LogOutUseCase>(
      () => LogOutUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<RegistrationUseCase>(
      () => RegistrationUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<ResendOtpUseCase>(
      () => ResendOtpUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<ResetPasswordUseCase>(
      () => ResetPasswordUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<SendForgotPasswordUseCase>(
      () => SendForgotPasswordUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<VerifyForgotPasswordOtpUseCase>(
      () => VerifyForgotPasswordOtpUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<VerifyOtpUseCase>(
      () => VerifyOtpUseCase(getIt<AuthRepository>()),
    );
    getIt.registerLazySingleton<GetProfileUseCase>(
      () => GetProfileUseCase(getIt<ProfileRepository>()),
    );
    getIt.registerLazySingleton<UpdateProfileAvatarUseCase>(
      () => UpdateProfileAvatarUseCase(getIt<ProfileRepository>()),
    );
    getIt.registerLazySingleton<UpdateProfileNameUseCase>(
      () => UpdateProfileNameUseCase(getIt<ProfileRepository>()),
    );
    getIt.registerLazySingleton<GetProductsUseCase>(
      () => GetProductsUseCase(getIt<ProductRepository>()),
    );
    getIt.registerLazySingleton<OpenBookContentUseCase>(
          () => OpenBookContentUseCase(
        getIt<ReaderRepository>(),
        getIt<BookFileRepository>(),
      ),
    );
    getIt.registerLazySingleton<DeleteCachedBookUseCase>(
          () => DeleteCachedBookUseCase(getIt<BookFileRepository>()),
    );
    getIt.registerLazySingleton<GetReadingModeUseCase>(
          () => GetReadingModeUseCase(getIt<UserSettingsRepository>()),
    );
    getIt.registerLazySingleton<SetReadingModeUseCase>(
          () => SetReadingModeUseCase(getIt<UserSettingsRepository>()),
    );
    getIt.registerLazySingleton<GetBookmarksUseCase>(
      () => GetBookmarksUseCase(getIt<BookmarkRepository>()),
    );
    getIt.registerLazySingleton<AddBookmarkUseCase>(
      () => AddBookmarkUseCase(getIt<BookmarkRepository>()),
    );
    getIt.registerLazySingleton<RemoveBookmarkUseCase>(
      () => RemoveBookmarkUseCase(getIt<BookmarkRepository>()),
    );
    getIt.registerLazySingleton<GetReadingProgressUseCase>(
          () => GetReadingProgressUseCase(getIt<ReadingProgressRepository>()),
    );
    getIt.registerLazySingleton<SaveReadingProgressUseCase>(
          () => SaveReadingProgressUseCase(getIt<ReadingProgressRepository>()),
    );
    getIt.registerLazySingleton<GetAnnotationsUseCase>(
          () => GetAnnotationsUseCase(getIt<AnnotationRepository>()),
    );
    getIt.registerLazySingleton<AddAnnotationUseCase>(
          () => AddAnnotationUseCase(getIt<AnnotationRepository>()),
    );
    getIt.registerLazySingleton<RemoveAnnotationUseCase>(
          () => RemoveAnnotationUseCase(getIt<AnnotationRepository>()),
    );
    getIt.registerLazySingleton<GetVoiceNotesUseCase>(
      () => GetVoiceNotesUseCase(getIt<VoiceNoteRepository>()),
    );
    getIt.registerLazySingleton<AddVoiceNoteUseCase>(
      () => AddVoiceNoteUseCase(getIt<VoiceNoteRepository>()),
    );
    getIt.registerLazySingleton<RemoveVoiceNoteUseCase>(
      () => RemoveVoiceNoteUseCase(getIt<VoiceNoteRepository>()),
    );
    getIt.registerLazySingleton<MoveVoiceNoteUseCase>(
      () => MoveVoiceNoteUseCase(getIt<VoiceNoteRepository>()),
    );
    getIt.registerLazySingleton<GetVoiceNoteAudioUseCase>(
      () => GetVoiceNoteAudioUseCase(getIt<VoiceNoteRepository>()),
    );
    // One player for the whole app, so a note keeps playing across screens.
    getIt.registerLazySingleton<VoiceNotePlayer>(
      () => VoiceNotePlayer(
        getIt<VoicePlaybackService>(),
        getIt<GetVoiceNoteAudioUseCase>(),
      ),
    );
    getIt.registerLazySingleton<GetChatThreadsUseCase>(
      () => GetChatThreadsUseCase(getIt<ChatRepository>()),
    );
    getIt.registerLazySingleton<CreateChatThreadUseCase>(
      () => CreateChatThreadUseCase(getIt<ChatRepository>()),
    );
    getIt.registerLazySingleton<DeleteChatThreadUseCase>(
      () => DeleteChatThreadUseCase(getIt<ChatRepository>()),
    );
    getIt.registerLazySingleton<GetChatMessagesUseCase>(
      () => GetChatMessagesUseCase(getIt<ChatRepository>()),
    );
    getIt.registerLazySingleton<AddChatMessageUseCase>(
      () => AddChatMessageUseCase(getIt<ChatRepository>()),
    );
    getIt.registerLazySingleton<AskBookUseCase>(
      () => AskBookUseCase(getIt<ChatRepository>()),
    );
  }
}

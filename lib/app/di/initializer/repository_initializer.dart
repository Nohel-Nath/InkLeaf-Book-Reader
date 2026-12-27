import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_cache_service.dart';
import 'package:inkleaf/app/core/services/book_download_service.dart';
import 'package:inkleaf/app/core/services/voice_audio_cache_service.dart';
import 'package:inkleaf/app/data/datasource/remote/voice_note/voice_note_remote_data_source.dart';
import 'package:inkleaf/app/data/repository_impl/voice_note_repository_impl.dart';
import 'package:inkleaf/app/domain/repository/voice_note_repository.dart';
import 'package:inkleaf/app/data/datasource/remote/annotation/annotation_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/auth/auth_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book/book_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/bookmark/bookmark_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book_upload/book_upload_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/classic_book/classic_book_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/review/review_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/product/product_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/report/report_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/explore/explore_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/chat/chat_remote_data_source.dart';
import 'package:inkleaf/app/data/repository_impl/annotation_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/chat_repository_impl.dart';
import 'package:inkleaf/app/domain/repository/chat_repository.dart';
import 'package:inkleaf/app/data/repository_impl/explore_repository_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/book_cover/book_cover_remote_data_source.dart';
import 'package:inkleaf/app/data/repository_impl/book_cover_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/report_repository_impl.dart';
import 'package:inkleaf/app/domain/repository/annotation_repository.dart';
import 'package:inkleaf/app/domain/repository/explore_repository.dart';
import 'package:inkleaf/app/data/repository_impl/review_repository_impl.dart';
import 'package:inkleaf/app/domain/repository/book_cover_repository.dart';
import 'package:inkleaf/app/domain/repository/report_repository.dart';
import 'package:inkleaf/app/domain/repository/review_repository.dart';
import 'package:inkleaf/app/data/datasource/remote/profile/profile_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/reading_progress/reading_progress_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/user_settings/user_settings_remote_data_source.dart';
import 'package:inkleaf/app/data/repository_impl/auth_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/book_file_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/book_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/bookmark_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/book_upload_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/classic_book_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/product_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/profile_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/reader_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/reading_progress_repository_impl.dart';
import 'package:inkleaf/app/data/repository_impl/user_settings_repository_impl.dart';
import 'package:inkleaf/app/di/service_locator.dart';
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

class RepositoryInitializer implements Initializer {
  @override
  Future<void> init() async {
    getIt.registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt<AuthRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt<ProfileRemoteDataSource>()),
    );
    getIt.registerLazySingleton<BookRepository>(
      () => BookRepositoryImpl(getIt<BookRemoteDataSource>()),
    );
    getIt.registerLazySingleton<BookUploadRepository>(
      () => BookUploadRepositoryImpl(getIt<BookUploadRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ExploreRepository>(
      () => ExploreRepositoryImpl(getIt<ExploreRemoteDataSource>()),
    );
    getIt.registerLazySingleton<BookCoverRepository>(
      () => BookCoverRepositoryImpl(getIt<BookCoverRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ReportRepository>(
      () => ReportRepositoryImpl(getIt<ReportRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ReviewRepository>(
      () => ReviewRepositoryImpl(getIt<ReviewRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ClassicBookRepository>(
      () => ClassicBookRepositoryImpl(getIt<ClassicBookRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(getIt<ProductDataSource>()),
    );
    getIt.registerLazySingleton<ReaderRepository>(
          () => ReaderRepositoryImpl(getIt<ReaderRemoteDataSource>()),
    );
    getIt.registerLazySingleton<BookFileRepository>(
          () => BookFileRepositoryImpl(
        getIt<ReaderRemoteDataSource>(),
        getIt<BookCacheService>(),
        getIt<BookDownloadService>(),
      ),
    );
    getIt.registerLazySingleton<UserSettingsRepository>(
          () => UserSettingsRepositoryImpl(getIt<UserSettingsRemoteDataSource>()),
    );
    getIt.registerLazySingleton<BookmarkRepository>(
      () => BookmarkRepositoryImpl(getIt<BookmarkRemoteDataSource>()),
    );
    getIt.registerLazySingleton<ReadingProgressRepository>(
          () => ReadingProgressRepositoryImpl(
        getIt<ReadingProgressRemoteDataSource>(),
      ),
    );
    getIt.registerLazySingleton<AnnotationRepository>(
          () => AnnotationRepositoryImpl(getIt<AnnotationRemoteDataSource>()),
    );
    getIt.registerLazySingleton<VoiceNoteRepository>(
      () => VoiceNoteRepositoryImpl(
        getIt<VoiceNoteRemoteDataSource>(),
        getIt<VoiceAudioCacheService>(),
        getIt<BookDownloadService>(),
      ),
    );
    getIt.registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(getIt<ChatRemoteDataSource>()),
    );
  }
}

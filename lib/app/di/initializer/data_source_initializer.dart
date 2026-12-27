import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/data/datasource/remote/annotation/annotation_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/annotation/annotation_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/auth/auth_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/auth/auth_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/bookmark/bookmark_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/bookmark/bookmark_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/book/book_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book/book_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/book_upload/book_upload_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book_upload/book_upload_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/chat/chat_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/chat/chat_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/classic_book/classic_book_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/classic_book/classic_book_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/explore/explore_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/explore/explore_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/report/report_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book_cover/book_cover_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/book_cover/book_cover_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/report/report_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/review/review_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/review/review_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/product/product_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/product/product_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/profile/profile_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/profile/profile_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/reader/reader_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/reading_progress/reading_progress_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/reading_progress/reading_progress_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/user_settings/user_settings_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/user_settings/user_settings_remote_data_source_impl.dart';
import 'package:inkleaf/app/data/datasource/remote/voice_note/voice_note_remote_data_source.dart';
import 'package:inkleaf/app/data/datasource/remote/voice_note/voice_note_remote_data_source_impl.dart';
import 'package:inkleaf/app/di/service_locator.dart';

class DataSourceInitializer implements Initializer {
  @override
  Future<void> init() async {
    getIt.registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<BookRemoteDataSource>(
      () => BookRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<BookUploadRemoteDataSource>(
      () => BookUploadRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ExploreRemoteDataSource>(
      () => ExploreRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<BookCoverRemoteDataSource>(
      () => BookCoverRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ReportRemoteDataSource>(
      () => ReportRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ReviewRemoteDataSource>(
      () => ReviewRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ClassicBookRemoteDataSource>(
      () => ClassicBookRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ProductDataSource>(
      () => ProductDataSourceImpl(),
    );
    getIt.registerLazySingleton<ReaderRemoteDataSource>(
          () => ReaderRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<UserSettingsRemoteDataSource>(
          () => UserSettingsRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<BookmarkRemoteDataSource>(
      () => BookmarkRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ReadingProgressRemoteDataSource>(
          () => ReadingProgressRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<AnnotationRemoteDataSource>(
          () => AnnotationRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<VoiceNoteRemoteDataSource>(
      () => VoiceNoteRemoteDataSourceImpl(getIt()),
    );
    getIt.registerLazySingleton<ChatRemoteDataSource>(
      () => ChatRemoteDataSourceImpl(getIt()),
    );
  }
}

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/core/services/book_cache_service.dart';
import 'package:inkleaf/app/core/services/book_cover_service.dart';
import 'package:inkleaf/app/core/services/book_download_service.dart';
import 'package:inkleaf/app/core/services/book_upload_service.dart';
import 'package:inkleaf/app/core/services/camera_service.dart';
import 'package:inkleaf/app/core/services/crop_service.dart';
import 'package:inkleaf/app/core/services/file_picker_service.dart';
import 'package:inkleaf/app/core/services/voice_audio_cache_service.dart';
import 'package:inkleaf/app/core/services/voice_playback_service.dart';
import 'package:inkleaf/app/core/services/voice_recorder_service.dart';
import 'package:inkleaf/app/di/service_locator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CoreInitializer implements Initializer {
  @override
  Future<void> init() async {
    // Register core services here (e.g. storage, session, logging).
    // Supabase.initialize() runs in main() before the DI graph is built.
    getIt.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
    getIt.registerLazySingleton<CameraService>(CameraService.new);
    getIt.registerLazySingleton<CropService>(CropService.new);
    getIt.registerLazySingleton<FilePickerService>(FilePickerService.new);
    getIt.registerLazySingleton<BookUploadService>(BookUploadService.new);
    getIt.registerLazySingleton<BookCacheService>(BookCacheService.new);
    getIt.registerLazySingleton<BookDownloadService>(BookDownloadService.new);
    getIt.registerLazySingleton<BookCoverService>(
      () => BookCoverService(getIt<BookCacheService>()),
    );
    getIt.registerLazySingleton<VoiceAudioCacheService>(
      VoiceAudioCacheService.new,
    );
    getIt.registerLazySingleton<VoiceRecorderService>(VoiceRecorderService.new);
    getIt.registerLazySingleton<VoicePlaybackService>(VoicePlaybackService.new);
  }
}

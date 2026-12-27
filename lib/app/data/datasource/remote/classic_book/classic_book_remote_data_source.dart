import 'package:inkleaf/app/domain/entities/classic_book_draft.dart';
import 'package:inkleaf/app/domain/entities/classic_book_entity.dart';
import 'package:inkleaf/app/domain/entities/classic_book_update.dart';

abstract class ClassicBookRemoteDataSource {
  Future<ClassicBookEntity> addClassicBook(ClassicBookDraft draft);

  Future<int> getLiveClassicCount();

  Future<List<ClassicBookEntity>> getClassicBooks();

  Future<ClassicBookEntity> updateClassicBook(ClassicBookUpdate update);

  Future<void> deleteClassicBook(String id);
}

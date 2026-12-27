import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/di/initializer/core_initializer.dart';
import 'package:inkleaf/app/di/initializer/data_source_initializer.dart';
import 'package:inkleaf/app/di/initializer/network_initializer.dart';
import 'package:inkleaf/app/di/initializer/repository_initializer.dart';
import 'package:inkleaf/app/di/initializer/use_case_initializer.dart';

class DiInitializer implements Initializer {
  @override
  Future<void> init() async {
    await CoreInitializer().init();
    await NetworkInitializer().init();
    await DataSourceInitializer().init();
    await RepositoryInitializer().init();
    await UseCaseInitializer().init();
  }
}

import 'package:smart_book_reader/smart_book_reader.dart';
import 'package:inkleaf/app/domain/entities/product_entity.dart';
import 'package:inkleaf/app/domain/repository/product_repository.dart';

class GetProductsUseCase extends NoParamUseCase<List<ProductEntity>> {
  final ProductRepository _repository;

  const GetProductsUseCase(this._repository);

  @override
  Future<Result<List<ProductEntity>>> call() {
    return _repository.getProducts();
  }
}

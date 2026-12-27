import 'package:inkleaf/app/data/model/response/product_response.dart';

abstract class ProductDataSource {
  Future<List<ProductResponse>> getProducts();
}

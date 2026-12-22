import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'catalog_api.g.dart';

@RestApi()
abstract class CatalogApi {
  factory CatalogApi(Dio dio, {String? baseUrl}) = _CatalogApi;

  @GET('products?limit=0&select=id,title,price,category,thumbnail,rating,stock')
  Future<CatalogResponse> fetch();
}

class CatalogResponse {
  CatalogResponse.fromJson(Map<String, dynamic> json)
    : products = (json['products'] as List).cast<Map<String, dynamic>>();
  final List<Map<String, dynamic>> products;
}

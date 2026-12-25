import '../../../core/network/api_endpoints.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/helper_service.dart';
import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../../../core/utils/constants.dart';
import '../model/product_model.dart';

class ProductRepository {
  /// One page of all products, or of those matching [query].
  Future<Result<ProductPage>> getProducts({
    required int limit,
    required int skip,
    String query = '',
  }) => _get(
    query.isEmpty ? ApiEndPoint.products : ApiEndPoint.searchProducts,
    ProductPage.tryParse,
    queryParameters: {
      if (query.isNotEmpty) 'q': query,
      'limit': limit,
      'skip': skip,
    },
  );

  Future<Result<ProductModel>> getProduct(int id) =>
      _get(ApiEndPoint.product(id), ProductModel.tryParse);

  Future<Result<T>> _get<T extends Object>(
    String endPoint,
    T? Function(Object?) parse, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final result = await AppService(
      httpMethods: HttpMethods.get,
      endPoint: endPoint,
      queryParameters: queryParameters,
    ).send();

    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final success):
        final value = parse(success.response.data);
        if (value != null) return Success(value);
        return Failure(
          NetworkErrorModel(
            title: Constants.unknownError,
            description: Constants.somethingWentWrong,
            statusCode: success.response.statusCode ?? Constants.codeUnknown,
          ),
        );
    }
  }
}

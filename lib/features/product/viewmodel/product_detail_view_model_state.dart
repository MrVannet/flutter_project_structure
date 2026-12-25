part of 'product_detail_view_model_cubit.dart';

@immutable
sealed class ProductDetailViewModelState {}

final class ProductDetailViewModelLoading extends ProductDetailViewModelState {}

final class ProductDetailViewModelLoaded extends ProductDetailViewModelState {
  final ProductModel product;

  ProductDetailViewModelLoaded(this.product);
}

final class ProductDetailViewModelFailure extends ProductDetailViewModelState {
  final NetworkErrorModel error;

  ProductDetailViewModelFailure(this.error);
}

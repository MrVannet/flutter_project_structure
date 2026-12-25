part of 'product_list_view_model_cubit.dart';

@immutable
sealed class ProductListViewModelState {}

final class ProductListViewModelLoading extends ProductListViewModelState {}

final class ProductListViewModelLoaded extends ProductListViewModelState {
  /// A new list every time a request ends, so the screen can tell when to ask
  /// for the next page.
  final List<ProductModel> products;
  final int total;
  final bool hasMore;

  /// Set when the next page failed to load.
  final NetworkErrorModel? loadMoreError;

  /// Set when reloading failed; [products] is then the last loaded data.
  final NetworkErrorModel? reloadError;

  ProductListViewModelLoaded({
    required this.products,
    required this.total,
    required this.hasMore,
    this.loadMoreError,
    this.reloadError,
  });
}

final class ProductListViewModelFailure extends ProductListViewModelState {
  final NetworkErrorModel error;

  ProductListViewModelFailure(this.error);
}

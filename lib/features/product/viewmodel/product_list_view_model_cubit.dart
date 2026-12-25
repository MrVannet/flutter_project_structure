import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../../../core/utils/helpers/debounce_helper.dart';
import '../../../shared/mixins/pagination_mixin.dart';
import '../model/product_model.dart';
import '../repository/product_repository.dart';

part 'product_list_view_model_state.dart';

/// The product list and its search: a search is the same list with a query.
class ProductListViewModelCubit extends Cubit<ProductListViewModelState>
    with PaginationMixin<ProductModel> {
  ProductListViewModelCubit(this._repository)
    : super(ProductListViewModelLoading());

  final ProductRepository _repository;
  final DebounceHelper _debounce = DebounceHelper();
  String _query = '';
  bool _busy = false;

  /// Number of the newest request. The answer to an older one is ignored, so
  /// slow results of an earlier search cannot replace the current ones.
  int _request = 0;

  /// Loads the first page. A loaded list stays visible meanwhile.
  Future<void> load() async {
    if (state is ProductListViewModelFailure) {
      emit(ProductListViewModelLoading());
    }
    final result = await _fetch(skip: 0);
    switch (result) {
      case null:
        return;
      case Success(:final value):
        reset();
        _add(value);
      case Failure(:final error):
        if (state is ProductListViewModelLoaded) {
          _emitLoaded(reloadError: error);
        } else {
          emit(ProductListViewModelFailure(error));
        }
    }
  }

  Future<void> loadMore() async {
    if (_busy || !hasMore || state is! ProductListViewModelLoaded) return;
    final result = await _fetch(skip: (page - 1) * perPage);
    switch (result) {
      case null:
        return;
      case Success(:final value):
        _add(value);
      case Failure(:final error):
        _emitLoaded(loadMoreError: error);
    }
  }

  /// Searches once the user stops typing. An empty [text] lists everything.
  void search(String text) {
    _debounce.run(() {
      final query = text.trim();
      if (query == _query) return;
      _query = query;
      emit(ProductListViewModelLoading());
      load();
    });
  }

  /// Null when the answer is no longer wanted.
  Future<Result<ProductPage>?> _fetch({required int skip}) async {
    final request = ++_request;
    _busy = true;
    final result = await _repository.getProducts(
      limit: perPage,
      skip: skip,
      query: _query,
    );
    if (isClosed || request != _request) return null;
    _busy = false;
    return result;
  }

  void _add(ProductPage value) {
    totalItem = value.total;
    addItems(value.products);
    _emitLoaded();
  }

  void _emitLoaded({
    NetworkErrorModel? loadMoreError,
    NetworkErrorModel? reloadError,
  }) => emit(
    ProductListViewModelLoaded(
      products: List.unmodifiable(items),
      total: totalItem,
      hasMore: hasMore,
      loadMoreError: loadMoreError,
      reloadError: reloadError,
    ),
  );

  @override
  Future<void> close() {
    _debounce.dispose();
    return super.close();
  }
}

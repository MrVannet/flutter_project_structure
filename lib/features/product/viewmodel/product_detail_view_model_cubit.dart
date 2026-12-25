import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../model/product_model.dart';
import '../repository/product_repository.dart';

part 'product_detail_view_model_state.dart';

class ProductDetailViewModelCubit extends Cubit<ProductDetailViewModelState> {
  ProductDetailViewModelCubit(this._repository, this.productId)
    : super(ProductDetailViewModelLoading());

  final ProductRepository _repository;
  final int productId;

  Future<void> load() async {
    if (state is! ProductDetailViewModelLoading) {
      emit(ProductDetailViewModelLoading());
    }
    final result = await _repository.getProduct(productId);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(ProductDetailViewModelLoaded(value));
      case Failure(:final error):
        emit(ProductDetailViewModelFailure(error));
    }
  }
}

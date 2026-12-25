import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../model/user_model.dart';
import '../repository/user_info_repository.dart';

part 'user_info_view_model_state.dart';

class UserInfoViewModelCubit extends Cubit<UserInfoViewModelState> {
  UserInfoViewModelCubit(this._repository) : super(UserInfoViewModelLoading());

  final UserInfoRepository _repository;
  Future<void>? _inFlight;

  /// Loads the user, or reloads it while the current data stays visible.
  /// Calls made during a load share it.
  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    final before = state;
    if (before is UserInfoViewModelFailure) emit(UserInfoViewModelLoading());
    final result = await _repository.getUserInfo();
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(UserInfoViewModelLoaded(value));
      case Failure(:final error):
        emit(
          before is UserInfoViewModelLoaded
              ? UserInfoViewModelLoaded(before.user, reloadError: error)
              : UserInfoViewModelFailure(error),
        );
    }
  }
}

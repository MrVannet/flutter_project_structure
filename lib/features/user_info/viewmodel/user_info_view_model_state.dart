part of 'user_info_view_model_cubit.dart';

@immutable
sealed class UserInfoViewModelState {}

final class UserInfoViewModelLoading extends UserInfoViewModelState {}

final class UserInfoViewModelLoaded extends UserInfoViewModelState {
  final UserModel user;

  /// Set when reloading failed; [user] is then the last loaded data.
  final NetworkErrorModel? reloadError;

  UserInfoViewModelLoaded(this.user, {this.reloadError});
}

final class UserInfoViewModelFailure extends UserInfoViewModelState {
  final NetworkErrorModel error;

  UserInfoViewModelFailure(this.error);
}

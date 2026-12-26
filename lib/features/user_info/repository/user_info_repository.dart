import '../../../core/network/api_endpoints.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/helper_service.dart';
import '../../../core/network/result.dart';
import '../model/user_model.dart';

/// Loads the signed-in user. An expired token is refreshed by [AppService].
class UserInfoRepository {
  Future<Result<UserModel>> getUserInfo() async {
    final service = AppService(
      httpMethods: HttpMethods.get,
      endPoint: ApiEndPoint.userInfo,
    );
    final result = await service.send();

    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final success):
        final body = success.response.data;
        final user = body is Map<String, dynamic>
            ? UserModel.fromJson(body)
            : null;
        if (user == null || !user.isValid) {
          return service.unusable(success);
        }
        return Success(user);
    }
  }
}

import 'package:flutter/foundation.dart' show Listenable, ValueListenable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/view/login_screen.dart';
import '../../features/auth/viewmodel/auth_view_model_bloc.dart';
import '../../features/home_screen/view/home_screen.dart';
import '../../features/home_screen/viewmodel/home_view_model_cubit.dart';
import '../../features/product/repository/product_repository.dart';
import '../../features/product/view/product_detail_screen.dart';
import '../../features/product/view/product_list_screen.dart';
import '../../features/product/viewmodel/product_detail_view_model_cubit.dart';
import '../../features/product/viewmodel/product_list_view_model_cubit.dart';
import '../../features/splash_screen/view/splash_screen.dart';
import '../../features/user_info/repository/user_info_repository.dart';
import '../../features/user_info/view/user_info_screen.dart';
import '../../features/user_info/viewmodel/user_info_view_model_cubit.dart';
import '../storage/secure_storage_service.dart';
import '../utils/app_globals.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';
  static const String userInfo = '/user-info';
  static const String products = '/products';
  static String product(int id) => '$products/$id';
}

/// Composes screens without cross-feature imports in feature views.
abstract final class ConfigRouter {
  static GoRouter createRouter({required ValueListenable<bool> startupReady}) =>
      GoRouter(
        navigatorKey: AppGlobals.navigatorKey,
        initialLocation: AppRoutes.splash,
        refreshListenable: Listenable.merge([
          startupReady,
          SecureStorageService.signedIn,
        ]),
        redirect: (context, state) {
          final atSplash = state.matchedLocation == AppRoutes.splash;
          final atLogin = state.matchedLocation == AppRoutes.login;

          // Fail closed while restoring the session, even on a deep link.
          if (!startupReady.value) return atSplash ? null : AppRoutes.splash;
          final signedIn = SecureStorageService.signedIn.value;
          if (atSplash) return signedIn ? AppRoutes.home : AppRoutes.login;
          if (!signedIn && !atLogin) return AppRoutes.login;
          if (signedIn && atLogin) return AppRoutes.home;
          return null;
        },
        routes: [
          GoRoute(
            path: AppRoutes.splash,
            builder: (context, state) => const SplashScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => BlocProvider(
              create: (_) => HomeViewModelCubit(),
              child: HomeScreen(
                onOpenProducts: () => context.push(AppRoutes.products),
                onOpenUserInfo: () => context.push(AppRoutes.userInfo),
                onLogout: () => context.read<AuthViewModelBloc>().add(
                  AuthLogoutRequested(),
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (context, state) => const LoginScreen(),
          ),
          GoRoute(
            path: AppRoutes.userInfo,
            builder: (context, state) => BlocProvider(
              create: (_) =>
                  UserInfoViewModelCubit(UserInfoRepository())..load(),
              child: const UserInfoScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.products,
            builder: (context, state) => BlocProvider(
              create: (_) =>
                  ProductListViewModelCubit(ProductRepository())..load(),
              child: ProductListScreen(
                onOpenProduct: (id) => context.push(AppRoutes.product(id)),
              ),
            ),
          ),
          GoRoute(
            path: '${AppRoutes.products}/:id',
            // A link with a broken id opens the list instead.
            redirect: (context, state) =>
                int.tryParse(state.pathParameters['id']!) == null
                ? AppRoutes.products
                : null,
            builder: (context, state) => BlocProvider(
              create: (_) => ProductDetailViewModelCubit(
                ProductRepository(),
                int.parse(state.pathParameters['id']!),
              )..load(),
              child: const ProductDetailScreen(),
            ),
          ),
        ],
      );
}

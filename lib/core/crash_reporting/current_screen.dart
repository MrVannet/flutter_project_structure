import 'package:flutter/widgets.dart';

/// Remembers the route name of the screen in front, for error reports.
class CurrentScreen extends NavigatorObserver {
  static Route<dynamic>? _route;

  /// The route `name` in `config_router.dart`, so it never contains an ID.
  static String? get name => _route?.settings.name;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _show(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _leave(route, previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _leave(route, previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == _route) _show(newRoute);
  }

  void _leave(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _route) _show(previousRoute);
  }

  /// Dialogs and bottom sheets are not screens.
  void _show(Route<dynamic>? route) {
    if (route is PageRoute) _route = route;
  }
}

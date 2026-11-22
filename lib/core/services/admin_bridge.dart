import 'package:flutter/material.dart';

class AdminBridge {
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
  static final ValueNotifier<bool> dockVisible = ValueNotifier<bool>(false);
  static final ValueNotifier<int> routeTick = ValueNotifier<int>(0);
  static final NavigatorObserver observer = _AdminObserver();
}

class _AdminObserver extends NavigatorObserver {
  @override
  void didPush(Route route, Route? previousRoute) {
    AdminBridge.routeTick.value++;
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    AdminBridge.routeTick.value++;
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    AdminBridge.routeTick.value++;
  }
}
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// 앱을 떠났다 돌아오는 것을 기기가 알리는 순서 그대로 흉내 낸다.
extension AppLifecycleTester on WidgetTester {
  /// 다른 앱으로 넘어간다.
  void leaveApp() => _pass([
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);

  /// 우리 앱으로 돌아온다.
  void comeBackToApp() => _pass([
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  void _pass(List<AppLifecycleState> states) =>
      states.forEach(binding.handleAppLifecycleStateChanged);
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sedae_budget/main.dart';
import 'package:sedae_budget/presentation/app_shell.dart';

import 'stub_server.dart';

/// 디자인 기준 폰 화면.
const phoneSize = Size(390, 844);

/// 위젯을 앱과 같은 껍데기([AppShell])에 띄운다. 테스트는 `MaterialApp`을 직접 만들지 않는다.
/// 기본은 [phoneSize]의 라이트 화면이고, 글꼴은 `test/flutter_test_config.dart`가 올린다.
extension AppTester on WidgetTester {
  /// 화면 크기를 정한다. 테스트가 끝나면 되돌린다.
  void useScreen(Size size) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    addTearDown(view.reset);
  }

  /// 앱 전체(라우터·가드·테마 모드까지)를 켜고, 스플래시를 지나 첫 화면이 응답을 다 받아 그릴 때까지 흘린다.
  /// [container]는 `fakeAppContainer`로 만든다. 점검 안내처럼 스플래시에 머물면 [staysOnSplash]를 켠다
  /// (스플래시의 움직임은 끝나지 않아 멈출 때까지 기다릴 수 없다).
  Future<void> bootApp(
    ProviderContainer container, {
    Size size = phoneSize,
    bool staysOnSplash = false,
  }) async {
    useScreen(size);
    await pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await pump(); // 스플래시
    await pump(const Duration(milliseconds: 2100)); // 스플래시 2초
    if (staysOnSplash) {
      await pump(const Duration(milliseconds: 300)); // 안내가 나타난다
    } else {
      await settle();
    }
  }

  /// [router]의 화면을 띄운다. 앱에 없는 경로·자리표시 화면이 필요한 테스트가 쓴다.
  Future<void> pumpRouter(
    GoRouter router, {
    ProviderContainer? container,
    Size size = phoneSize,
    bool dark = false,
  }) {
    useScreen(size);
    final app = AppShell(
      router: router,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    );
    return pumpWidget(
      container == null
          ? app
          : UncontrolledProviderScope(container: container, child: app),
    );
  }

  /// 화면 [page] 하나를 띄운다. 다른 화면으로 가는 길은 없다(그것은 [bootApp]으로 본다).
  Future<void> pumpPage(
    Widget page, {
    ProviderContainer? container,
    Size size = phoneSize,
    bool dark = false,
  }) => pumpRouter(
    GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => page)],
    ),
    container: container,
    size: size,
    dark: dark,
  );

  /// 화면 조각 [part]를 빈 화면의 본문에 띄운다.
  Future<void> pumpPart(
    Widget part, {
    ProviderContainer? container,
    Size size = phoneSize,
    bool dark = false,
  }) => pumpPage(
    Scaffold(body: part),
    container: container,
    size: size,
    dark: dark,
  );
}

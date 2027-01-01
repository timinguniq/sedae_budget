import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:sedae_budget/theme/theme.dart';

final _lightTheme = materialTheme(LightTheme());
final _darkTheme = materialTheme(DarkTheme());

/// 앱의 껍데기: [router]의 화면에 테마·한국어·고정한 글자 크기를 씌운다.
/// 앱(`main.dart`)과 위젯 테스트(`test/helper/app_tester.dart`)가 이것으로 화면을 띄워 같은 모습으로 돈다.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.router,
    this.themeMode = ThemeMode.system,
  });

  final GoRouter router;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    builder: (context, child) => MediaQuery(
      // 글자 크기는 고정하고 기기의 글자 크기 설정을 따르지 않는다(사용자 결정 2026-10-24, docs/architecture.md 테마).
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: child!,
    ),
    routerConfig: router,
    title: '세대 가계부',
    // 앱은 한국어 하나다. Material 위젯의 문구(날짜 선택 창 등)도 기기 언어와 상관없이 한국어로 둔다.
    supportedLocales: const [Locale('ko')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: _lightTheme,
    darkTheme: _darkTheme,
    themeMode: themeMode,
  );
}

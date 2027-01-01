import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/core/ads/index.dart';
import 'package:sedae_budget/core/dependency_injection/dependency_injection.dart';
import 'package:sedae_budget/core/local_storage/secure_auth_token_store.dart';
import 'package:sedae_budget/core/util/logger/custom_logger.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _logger = CustomLogger.create(tag: 'main');

Future<void> main() async {
  unawaited(
    runZonedGuarded(
      () async {
        WidgetsFlutterBinding.ensureInitialized();

        await initializeDateFormatting();
        final prefs = await SharedPreferences.getInstance();
        configureServerDependencies(await SecureAuthTokenStore.open(prefs));
        configureAdDependencies(prefs);
        configureThemeDependencies(prefs);
        configureAppStatusDependencies();
        unawaited(locator<AdService>().initialize()); // 부팅을 막지 않고 미리 워밍업

        // Firebase는 아직 초기화하지 않는다(firebase_options.dart 없음). 그래서 아래 설정은 실패하고,
        // 실패하면 건너뛴다.
        try {
          FlutterError.onError =
              FirebaseCrashlytics.instance.recordFlutterFatalError;
          await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
            !kDebugMode,
          );
          await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(
            !kDebugMode,
          );
        } catch (e, s) {
          _logger.w('Firebase unavailable (local boot): $e', stackTrace: s);
        }

        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);

        runApp(
          UncontrolledProviderScope(
            container: appContainer(),
            child: const MyApp(),
          ),
        );
      },
      (e, s) {
        // 글로벌 에러 핸들링
        _logger.e('Unhandled Exception:', error: e, stackTrace: s);
        try {
          FirebaseCrashlytics.instance.recordError(e, s, fatal: true);
        } catch (_) {
          // Crashlytics unavailable (local boot); ignore.
        }
      },
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 쓰는 중에 점검·업데이트가 걸리면 지금 화면 위에 안내한다(앱을 켤 때는 스플래시가 안내한다).
    ref.listen(appStatusUpdatesProvider, (_, next) {
      final navigator = rootNavigatorKey.currentContext;
      final status = next.value;
      if (navigator != null && status != null) {
        unawaited(
          showAppStatusDialog(
            navigator,
            status,
            exitApp: ref.read(appExitProvider),
          ),
        );
      }
    });
    return AppShell(
      router: ref.watch(routerProvider),
      themeMode: ref.watch(themeModeProvider),
    );
  }
}

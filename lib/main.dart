import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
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

        // 설정은 네이티브 파일(google-services.json·GoogleService-Info.plist)에서 읽는다(docs/release.md).
        // 파일이 없으면 실패하고, 그러면 Firebase 없이 켠다.
        try {
          await Firebase.initializeApp();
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

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // 앱을 켜 둔 채 달이 바뀌었을 수 있다.
      onResume: () => ref.read(selectedMonthProvider.notifier).catchUp(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

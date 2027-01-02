import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// `lib/<layer>` 아래 .dart 파일(생성 파일 제외)의 import 줄에서
/// [forbidden] 패키지 경로 접두어가 나오면 위반으로 모은다.
/// [skip]이 true를 돌려주는 파일은 검사에서 제외한다.
List<String> violations(
  String layer,
  List<String> forbidden, {
  bool Function(String path)? skip,
}) {
  final out = <String>[];
  final files = Directory(
    'lib/$layer',
  ).listSync(recursive: true).whereType<File>();
  for (final f in files) {
    final p = f.path;
    if (!p.endsWith('.dart') ||
        p.endsWith('.g.dart') ||
        p.endsWith('.freezed.dart')) {
      continue;
    }
    if (skip?.call(p) ?? false) continue;
    for (final line in f.readAsLinesSync()) {
      if (!line.startsWith('import ')) continue;
      for (final pkg in forbidden) {
        if (line.contains("'package:$pkg")) out.add('$p → $line');
      }
    }
  }
  return out;
}

/// [dir] 아래 .dart 파일(생성 파일 제외)의 코드(`//` 주석 제외)에서 [pattern]과 맞는 곳을 `경로 → 글자`로 모은다.
/// [skip]이 true를 돌려주는 파일은 검사에서 제외한다.
List<String> codeMatches(
  String dir,
  RegExp pattern, {
  bool Function(String path)? skip,
}) {
  final out = <String>[];
  for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
    final p = f.path;
    if (!p.endsWith('.dart') ||
        p.endsWith('.g.dart') ||
        p.endsWith('.freezed.dart')) {
      continue;
    }
    if (skip?.call(p) ?? false) continue;
    final code = f
        .readAsLinesSync()
        // 줄 끝 주석도 뺀다. 뒤에 따옴표가 있으면 글자 속의 `//`일 수 있어 남긴다.
        .map((l) => l.replaceFirst(RegExp(r'''^\s*//.*|\s//[^'"]*$'''), ''))
        .join('\n');
    for (final m in pattern.allMatches(code)) {
      out.add('$p → ${m[0]}');
    }
  }
  return out;
}

/// `lib/<path>` 바로 아래 폴더 이름.
List<String> subfolders(String path) => Directory('lib/$path')
    .listSync()
    .whereType<Directory>()
    .map((d) => d.uri.pathSegments.lastWhere((s) => s.isNotEmpty))
    .toList();

void main() {
  test('data는 data_source(local/remote)·dto·repository_impl 폴더로만 구성한다', () {
    expect(
      subfolders('data'),
      unorderedEquals(['data_source', 'dto', 'repository_impl']),
    );
    expect(
      subfolders('data/data_source'),
      unorderedEquals(['local', 'remote']),
    );
  });

  test('domain은 manager·repository·usecase 폴더로만 구성한다', () {
    expect(
      subfolders('domain'),
      everyElement(isIn(['manager', 'repository', 'usecase'])),
    );
  });

  // 오류 규약: 실패를 Result로만 전달한다. throw/null/삼킴으로 갈라지지 않게 고정한다.
  test('domain/repository의 비동기(Future) 메서드는 모두 Future<Result<...>>를 돌려준다', () {
    final offenders = <String>[];
    for (final f
        in Directory(
          'lib/domain/repository',
        ).listSync().whereType<File>().where(
          (f) => f.path.endsWith('.dart') && !f.path.endsWith('index.dart'),
        )) {
      for (final line in f.readAsLinesSync()) {
        final t = line.trim();
        if (!t.startsWith('Future<')) continue;
        if (!t.startsWith('Future<Result<')) offenders.add('${f.path} → $t');
      }
    }
    expect(offenders, isEmpty);
  });

  test('domain은 data/presentation/core/theme/flutter를 import하지 않는다', () {
    expect(
      violations('domain', [
        'sedae_budget/data',
        'sedae_budget/presentation',
        'sedae_budget/core',
        'sedae_budget/theme',
        'flutter/',
      ]),
      isEmpty,
    );
  });

  test('data는 presentation/theme/flutter를 import하지 않는다', () {
    expect(
      violations('data', [
        'sedae_budget/presentation',
        'sedae_budget/theme',
        'flutter/',
      ]),
      isEmpty,
    );
  });

  // 호출·실패 번역·엔티티 변환은 repository_impl이 한다.
  test('data_source/remote의 명세는 선언만 한다', () {
    bool notSpec(String p) => !p.endsWith('_api.dart') || p.contains('/stub/');
    const remote = 'data/data_source/remote';
    expect(
      violations(remote, [
        'sedae_budget/core',
        'sedae_budget/domain',
        'sedae_budget/entity',
      ], skip: notSpec),
      isEmpty,
    );
    expect(
      codeMatches(
        'lib/$remote',
        RegExp(r'=>|\)\s*\{|\basync\b|\bget\s+\w+'),
        skip: notSpec,
      ),
      isEmpty,
    );
  });

  // 의존성 교체 seam은 service/*_provider.dart 하나다. 화면·viewmodel은 provider를 통해서만 얻는다.
  test('presentation에서 DI(locator) 접근은 service provider에서만 한다', () {
    expect(
      violations(
        'presentation',
        [
          'sedae_budget/core/dependency_injection',
          'sedae_budget/core/core.dart',
        ],
        skip: (p) =>
            p.startsWith('lib/presentation/service/') &&
            p.endsWith('_provider.dart'),
      ),
      isEmpty,
    );
  });

  // 어느 경로에 무엇을 넘기는지는 route/만 안다. 밖에서 직접 열면 넘길 값을 빠뜨려도 컴파일된다.
  test('화면은 route/의 OpenScreen으로만 연다(go_router를 직접 부르지 않는다)', () {
    // import하지 않으면 `context.push`도 `GoRouter.of(context)`도 컴파일되지 않는다.
    expect(
      violations(
        'presentation',
        ['go_router/'],
        skip: (p) =>
            p.startsWith('lib/presentation/route/') ||
            p == 'lib/presentation/app_shell.dart' || // MaterialApp.router
            p == 'lib/presentation/page/main/main_shell.dart' || // 탭
            p == 'lib/presentation/widget/dialog/custom_dialog.dart', // 결과
      ),
      isEmpty,
    );
    const open = r'(go|push|pushReplacement|replace)(Named)?';
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(
          // 부르지 않고 넘기기만 하는 것(`onTap: context.push`)도 잡는다.
          r'\bRoutePath\b|\bcontext\s*\.\s*'
          '$open'
          r'\b|\.\s*'
          '$open'
          r'\s*(<[^()]*>)?\(',
        ),
        skip: (p) => p.startsWith('lib/presentation/route/'),
      ),
      isEmpty,
    );
  });

  // 돌아갈 화면이 없을 때(주소로 바로 연 경우) pop은 던진다. popOrHome은 홈으로 간다.
  test('화면은 route/의 CloseScreen으로만 닫는다(pop을 직접 부르지 않는다)', () {
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\bcontext\s*\.\s*pop\b'),
        skip: (p) =>
            p.startsWith('lib/presentation/route/') ||
            // 안내 창은 결과를 돌려주며 자기만 닫는다.
            p == 'lib/presentation/widget/dialog/custom_dialog.dart',
      ),
      isEmpty,
    );
    // 시트는 Navigator로 자기를 닫지만, 화면은 쓰지 않는다.
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\bNavigator\b'),
        skip: (p) => !p.endsWith('.page.dart'),
      ),
      isEmpty,
    );
  });

  // 자릿수·기호·음수 표기가 화면마다 갈라지지 않게 한다.
  test('금액은 WonText로만 쓴다(NumberFormat·₩를 직접 쓰지 않는다)', () {
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\bNumberFormat\b|₩'),
        skip: (p) => p == 'lib/presentation/widget/common/won_text.dart',
      ),
      isEmpty,
    );
  });

  // 직접 견주면 빈 달·또래 없음 규칙을 건너뛴다.
  test('화면은 또래 비교를 MonthOverview에서 읽는다(PeerStats로 직접 견주지 않는다)', () {
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(
          r'\b(compareTotal|compareCategory|rankOf|largestCategoryGap|avgByCategory)\b'
          r'|\bPeerComparison\s*\.\s*of\b',
        ),
      ),
      isEmpty,
    );
  });

  // 쓰기가 서버에 반영됐을 수 있는지는 guardApi가 정한 ErrorResult.mayHaveApplied로만 본다.
  test('끊김·시간 초과·서버 오류의 실패 이유는 정하는 곳과 문구만 안다', () {
    const reason = r'(timeout|offline|server|unknown)\b';
    expect(
      codeMatches(
        'lib',
        RegExp(
          r'\bFailureReason\s*\.\s*'
          '$reason'
          r'|\breason\s*[=!]=\s*\.\s*'
          '$reason',
        ),
        skip: (p) =>
            // 이유를 정한다.
            p == 'lib/data/repository_impl/api_call.dart' ||
            p == 'lib/core/http_client/session.dart' ||
            p == 'lib/data/repository_impl/social_sdk_id_token_provider.dart' ||
            // 이유를 말한다.
            p == 'lib/presentation/widget/common/failure_message.dart',
      ),
      isEmpty,
    );
  });

  // 직접 다루면 중복 실행 막기나 실패 안내를 빠뜨려도 컴파일된다.
  test('화면은 사용자 동작의 Result를 UserActionRunner로만 다룬다', () {
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\b(failureMessage|showSnackBar|failureOrNull|unwrap)\b'),
        skip: (p) =>
            p.endsWith('.view_model.dart') ||
            p == 'lib/presentation/widget/common/failure_message.dart' ||
            p == 'lib/presentation/widget/common/user_action_runner.dart' ||
            // 불러오기 실패는 동작이 아니라 화면에 그린다.
            p == 'lib/presentation/page/budget/widget/load_error_view.dart',
      ),
      isEmpty,
    );
  });

  // 언제 읽고 세션이 바뀌면 어떻게 하는지는 session_data.view_model.dart만 정한다.
  test('세션에 묶인 서버 데이터는 readSessionData·readMonthScreenData로 읽는다', () {
    const login = 'lib/presentation/page/login';
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\bauthProvider\s*\.\s*future\b'),
        skip: (p) => p == '$login/session_data.view_model.dart',
      ),
      isEmpty,
    );
    expect(
      codeMatches(
        'lib/presentation',
        RegExp(r'\b(watch|listen)\(\s*authProvider\b(?!\s*\.\s*notifier)'),
        skip: (p) =>
            !p.endsWith('.view_model.dart') ||
            p == '$login/session_data.view_model.dart',
      ),
      isEmpty,
    );
  });

  // 테스트가 껍데기를 따로 만들면 앱의 테마·한국어·글자 크기가 빠진 화면을 검사하게 된다.
  test('위젯 테스트는 앱과 같은 껍데기(test/helper/app_tester.dart)로 띄운다', () {
    expect(
      codeMatches(
        'test',
        RegExp(r'\b(Material|Cupertino|Widgets)App(\.router)?\('),
      ),
      isEmpty,
    );
  });

  // composition root(DI)는 data·domain 구현을 모두 안다. 배럴이 다시 내보내면
  // 배럴을 import한 모든 파일(로거 → data 등)이 전이로 data·domain에 묶인다.
  test('core/core.dart는 composition root를 export하지 않는다', () {
    final exports = File('lib/core/core.dart').readAsLinesSync().where(
      (l) => l.startsWith('export ') && l.contains('dependency_injection'),
    );
    expect(exports, isEmpty);
  });

  test('composition root는 main·service provider만 import한다', () {
    final offenders = <String>[];
    for (final layer in [
      'core',
      'data',
      'domain',
      'entity',
      'presentation',
      'theme',
    ]) {
      offenders.addAll(
        violations(
          layer,
          ['sedae_budget/core/dependency_injection'],
          skip: (p) =>
              p.startsWith('lib/core/dependency_injection/') ||
              (p.startsWith('lib/presentation/service/') &&
                  p.endsWith('_provider.dart')),
        ),
      );
    }
    expect(offenders, isEmpty);
  });

  test('presentation은 data(repository_impl·dto·data_source)를 import하지 않는다', () {
    expect(violations('presentation', ['sedae_budget/data']), isEmpty);
  });

  test('presentation/page는 저장 기술(shared_preferences)을 직접 쓰지 않는다', () {
    expect(violations('presentation/page', ['shared_preferences']), isEmpty);
  });

  test('theme은 presentation/domain/data를 import하지 않는다', () {
    expect(
      violations('theme', [
        'sedae_budget/presentation',
        'sedae_budget/domain',
        'sedae_budget/data',
      ]),
      isEmpty,
    );
  });

  test('entity는 상위 계층/flutter를 import하지 않는다', () {
    expect(
      violations('entity', [
        'sedae_budget/core',
        'sedae_budget/domain',
        'sedae_budget/data',
        'sedae_budget/presentation',
        'sedae_budget/theme',
        'flutter/',
      ]),
      isEmpty,
    );
  });

  test('core는 composition root 외에는 domain/data를 import하지 않는다', () {
    expect(
      violations('core', [
        'sedae_budget/domain',
        'sedae_budget/data',
      ], skip: (p) => p.startsWith('lib/core/dependency_injection/')),
      isEmpty,
    );
  });

  // core는 기술 기반이다. 화면(대화상자 등)은 presentation이 띄운다.
  test('core는 presentation/theme를 import하지 않는다', () {
    expect(
      violations('core', ['sedae_budget/presentation', 'sedae_budget/theme']),
      isEmpty,
    );
  });

  test('HTTP(dio)는 core/data에만 있다', () {
    for (final layer in ['domain', 'entity', 'presentation', 'theme']) {
      expect(violations(layer, ['dio/']), isEmpty, reason: layer);
    }
  });

  // AdService 경계(ad_service.dart)도 SDK를 모른다. 화면은 LoadedBanner만 받는다.
  test('광고 SDK(google_mobile_ads)는 AdMob 구현에만 있다', () {
    for (final layer in [
      'core',
      'data',
      'domain',
      'entity',
      'presentation',
      'theme',
    ]) {
      expect(
        violations(layer, [
          'google_mobile_ads/',
        ], skip: (p) => p == 'lib/core/ads/admob_ad_service.dart'),
        isEmpty,
        reason: layer,
      );
    }
  });

  test('data의 로컬 저장 기술은 data_source/local에서만 쓴다', () {
    expect(
      violations('data', [
        'drift/',
        'shared_preferences/',
        'flutter_secure_storage/',
      ], skip: (p) => p.startsWith('lib/data/data_source/local/')),
      isEmpty,
    );
  });
}

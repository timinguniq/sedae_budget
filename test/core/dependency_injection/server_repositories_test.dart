import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/core.dart';
import 'package:sedae_budget/core/dependency_injection/server_repositories.dart';
import 'package:sedae_budget/data/data.dart';
import 'package:sedae_budget/entity/entity.dart';

import '../../helper/stub_server.dart';

void main() {
  // 앱은 requestLog를 넘기지 않는다. 기본값이 release 여부를 따르는지는 release가 아닌 VM 테스트에서
  // 로그가 남는 것으로만 확인할 수 있다(release에서 끄는 쪽은 connectToServer 테스트가 본다).
  test('requestLog를 넘기지 않으면 release가 아닐 때 요청 로그를 남긴다', () async {
    final lines = <String>[];
    await runZoned(
      () async {
        final server = ServerRepositories.connect(
          env: AppEnvironment.local,
          tokenStore: MemoryAuthTokenStore(),
          localServer: StubApiInterceptor.new,
        );
        await server.auth.signIn(AuthProvider.kakao);
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => lines.add(line),
      ),
    );
    expect(lines.join('\n'), contains('/v1/auth/login'));
  });

  // Stub 토큰은 Stub 서버만 받는다. 진짜 서버에는 소셜 SDK가 준 것만 보낸다.
  test('제공자마다 제 SDK로 로그인한다', () {
    final sdks = ServerRepositories.socialSdks();
    expect(sdks.keys, unorderedEquals(AuthProvider.values));
    expect(sdks[AuthProvider.kakao], isA<KakaoLogin>());
    expect(sdks[AuthProvider.naver], isA<NaverLogin>());
    expect(sdks[AuthProvider.google], isA<GoogleLogin>());
    expect(sdks[AuthProvider.apple], isA<AppleLogin>());
  });

  test('local이 아니면 소셜 SDK로 로그인한다', () async {
    final faults = ServerFaults();
    final server = ServerRepositories.connect(
      env: AppEnvironment.prod,
      tokenStore: MemoryAuthTokenStore(),
      localServer: StubApiInterceptor.new,
      beforeServer: [faults],
      requestLog: false,
    );
    for (final provider in AuthProvider.values) {
      // 테스트에는 SDK도 키도 없다.
      final failure = (await server.auth.signIn(provider)).failureOrNull;
      expect(failure?.reason, FailureReason.unknown, reason: provider.name);
    }
    expect(faults.count('POST', '/v1/auth/login'), 0);
  });
}

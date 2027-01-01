import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';

import '../../helper/fakes.dart';

/// kakao로 로그인해 둔 서버.
Future<StubServer> _signedIn() async {
  final server = StubServer();
  await server.signIn(AuthProvider.kakao);
  return server;
}

const _signedOut = SignInState.signedOut();
const _expired = SignInState.signedOut(SignOutReason.expired);
const _deleted = SignInState.signedOut(SignOutReason.accountDeleted);

void main() {
  test('signIn saves user; signOut clears', () async {
    final c = fakeContainer();
    expect(await c.read(authProvider.future), _signedOut);
    await c.read(authProvider.notifier).signIn(AuthProvider.kakao);
    expect(c.read(authProvider).value?.user?.provider, AuthProvider.kakao);
    expect(c.read(authProvider).value?.user?.nickname, '카카오 사용자');
    await c.read(authProvider.notifier).signOut();
    expect(c.read(authProvider).value, _signedOut);
  });

  // 로그인 실패를 오류 상태로 두면 가드가 '서버에 연결하지 못함'으로 읽는다. 실패는 결과로만 알린다.
  test('로그인이 실패하면 로그아웃 상태로 두고 실패를 돌려준다', () async {
    final server = StubServer();
    server.faults.fail('POST', '/v1/auth/login');
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);

    final res = await c.read(authProvider.notifier).signIn(AuthProvider.kakao);

    expect(res.failureOrNull?.reason, FailureReason.offline);
    expect(c.read(authProvider), const AsyncData(_signedOut));
  });

  test('쓰는 중 세션이 만료되면 로그아웃되고, 로그인에 실패해도 만료를 알린 채다. 다시 로그인하면 로그인 상태다', () async {
    final server = await _signedIn();
    final c = fakeContainer(server: server);
    expect((await c.read(authProvider.future)).user, testUser);

    await server.expireSession();
    await Future<void>.delayed(Duration.zero);

    expect(c.read(authProvider).value, _expired);

    server.faults.fail('POST', '/v1/auth/login', times: 1);
    await c.read(authProvider.notifier).signIn(AuthProvider.kakao);
    expect(c.read(authProvider).value, _expired);
    await c.read(authProvider.notifier).signIn(AuthProvider.kakao);
    expect(c.read(authProvider).value?.user, testUser);
  });

  test('직접 로그아웃하면 알릴 이유가 없다', () async {
    final server = await _signedIn();
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);
    await server.expireSession();
    await Future<void>.delayed(Duration.zero);

    await c.read(authProvider.notifier).signOut();

    expect(c.read(authProvider).value, _signedOut);
  });

  // 앱을 켤 때도 쓰는 중과 같다: 왜 다시 로그인해야 하는지 알린다.
  test('앱을 켤 때 저장된 토큰이 거부되면 로그아웃 상태로 두고 만료를 알린다', () async {
    final server = await _signedIn();
    server.tokens.token = 'expired';
    final c = fakeContainer(server: server);

    expect(await c.read(authProvider.future), _expired);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authProvider).value, _expired);
  });

  // 이전에는 결과를 버려서 화면만 로그아웃되고 다음 실행에 다시 로그인됐다.
  test('로컬 토큰을 못 지우면 로그인 상태로 두고 실패를 돌려준다', () async {
    final server = await _signedIn();
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);
    server.tokens.failClear = true;

    final res = await c.read(authProvider.notifier).signOut();

    expect(res.failureOrNull?.reason, FailureReason.unknown);
    expect(c.read(authProvider).value?.user, testUser);
  });

  test('세션 확인에 실패하면 retry로 다시 확인한다', () async {
    final server = await _signedIn();
    server.faults.fail('GET', '/v1/me', times: 1);
    final c = fakeContainer(server: server);
    await expectLater(
      c.read(authProvider.future),
      throwsA(isA<ResultFailure>()),
    );

    c.read(authProvider.notifier).retry();

    expect((await c.read(authProvider.future)).user, testUser);
  });

  test('탈퇴하면 탈퇴를 알리는 로그아웃 상태다. 확인하면 알릴 것이 없다', () async {
    final server = await _signedIn();
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);

    final res = await c.read(authProvider.notifier).deleteAccount();

    expect(res.failureOrNull, isNull);
    expect(c.read(authProvider), const AsyncData(_deleted));

    c.read(authProvider.notifier).confirmDeleted();
    expect(c.read(authProvider), const AsyncData(_signedOut));
  });

  // 서버가 계정을 지운 직후 다른 요청이 먼저 401을 받으면 만료로 알려진다. 탈퇴한 것이지 만료가 아니다.
  test('탈퇴 응답보다 만료가 먼저 와도, 탈퇴를 알린다', () async {
    final server = await _signedIn();
    final reply = server.faults.hold('DELETE', '/v1/me');
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);
    final deleting = c.read(authProvider.notifier).deleteAccount();
    await pumpEventQueue(); // 탈퇴 요청이 지금 토큰을 달고 떠난다
    await server.expireSession();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authProvider).value, _expired);

    reply.complete();
    expect((await deleting).failureOrNull, isNull);

    expect(c.read(authProvider).value, _deleted);
  });

  // 기기에서 토큰을 못 지우면, 탈퇴 전에 보낸 요청의 401이 늦게 와서 만료를 알린다.
  test('탈퇴한 뒤 늦게 온 만료는 탈퇴 완료를 덮지 않는다. 확인한 뒤에도 같다', () async {
    final server = StubServer();
    await server.signIn(AuthProvider.kakao);
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);
    final holds = [
      server.faults.hold('GET', '/v1/categories'),
      server.faults.hold('GET', '/v1/me/profile'),
    ];
    final others = [server.categories.getAll(), server.profiles.current()];
    await pumpEventQueue();
    server.tokens.failClear = true;
    await c.read(authProvider.notifier).deleteAccount();

    holds[0].complete();
    await others[0];
    await pumpEventQueue();
    expect(
      c.read(authProvider).value,
      const SignInState.signedOut(SignOutReason.accountDeleted),
    );

    c.read(authProvider.notifier).confirmDeleted();
    holds[1].complete();
    await others[1];
    await pumpEventQueue();
    expect(c.read(authProvider).value, const SignInState.signedOut());
  });

  test('탈퇴하지 못하면 로그인 상태로 두고 실패를 돌려준다', () async {
    final server = await _signedIn();
    server.faults.fail('DELETE', '/v1/me');
    final c = fakeContainer(server: server);
    await c.read(authProvider.future);

    final res = await c.read(authProvider.notifier).deleteAccount();

    expect(res.failureOrNull?.reason, FailureReason.offline);
    expect(c.read(authProvider).value?.user, testUser);
  });
}

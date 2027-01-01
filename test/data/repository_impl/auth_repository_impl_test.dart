import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/data/data.dart';
import 'package:sedae_budget/domain/domain.dart';
import 'package:sedae_budget/entity/entity.dart';

import '../../helper/stub_server.dart';

/// 요청받은 소셜 로그인을 기록하고 고정 토큰을 준다.
class _FixedToken implements SocialIdTokenProvider {
  final asked = <AuthProvider>[];

  @override
  Future<Result<String>> idToken(AuthProvider provider) async {
    asked.add(provider);
    return Result.success('t-${provider.name}');
  }
}

/// 소셜 SDK 쪽에서 토큰을 받지 못하는 상황.
class _FailingToken implements SocialIdTokenProvider {
  @override
  Future<Result<String>> idToken(AuthProvider provider) async =>
      const Result.failure(
        ErrorResult(reason: FailureReason.unknown, message: '소셜 로그인이 취소되었습니다.'),
      );
}

void main() {
  late StubServer server;
  late MemoryAuthTokenStore tokens;
  late AuthRepository repo;

  setUp(() {
    server = StubServer();
    tokens = server.tokens;
    repo = server.auth;
  });

  test('no token → 이유 없는 로그아웃', () async {
    expect((await repo.signInState()).unwrap(), const SignInState.signedOut());
  });

  test(
    'signIn stores token and returns user; signInState round-trips',
    () async {
      final u = (await repo.signIn(AuthProvider.naver)).unwrap();
      expect(u.nickname, '네이버 사용자');
      expect(u.provider, AuthProvider.naver);
      expect(tokens.token, isNotEmpty);
      expect(
        (await repo.signInState()).unwrap().user?.provider,
        AuthProvider.naver,
      );
    },
  );

  test('소셜 id_token을 받아 서버 세션으로 바꾼다', () async {
    final social = _FixedToken();
    final auth = AuthRepositoryImpl(
      AuthApi(server.dio),
      server.session,
      social,
    );
    expect(
      (await auth.signIn(AuthProvider.kakao)).unwrap().provider,
      AuthProvider.kakao,
    );
    expect(social.asked, [AuthProvider.kakao]);
  });

  test('id_token을 못 받으면 서버를 부르지 않고 그 실패를 돌려준다', () async {
    final auth = AuthRepositoryImpl(
      AuthApi(server.dio),
      server.session,
      _FailingToken(),
    );
    final res = await auth.signIn(AuthProvider.kakao);
    expect(res.failureOrNull?.message, '소셜 로그인이 취소되었습니다.');
    expect(server.faults.count('POST', '/v1/auth/login'), 0);
    expect(tokens.token, isNull);
  });

  test('invalid token → 401 → token cleared, 만료된 로그아웃으로 성공', () async {
    tokens.token = 'garbage';
    final res = await repo.signInState();
    expect(res.failureOrNull, isNull, reason: '무효 세션은 실패가 아니라 로그아웃이다');
    expect(res.unwrap(), const SignInState.signedOut(SignOutReason.expired));
    expect(tokens.token, isNull);
  });

  test('서버가 저장된 토큰을 거부하면 sessionEnded로 만료를 알린다', () async {
    await repo.signIn(AuthProvider.kakao);
    final ended = expectLater(repo.sessionEnded, emits(SignOutReason.expired));
    tokens.token = 'garbage';
    await repo.signInState();
    await ended;
  });

  test('signOut은 기기 토큰을 지우고 서버 세션도 끝낸다', () async {
    await repo.signIn(AuthProvider.google);
    final old = tokens.token;
    expect((await repo.signOut()).failureOrNull, isNull);
    expect(tokens.token, isNull);
    // 지운 토큰으로 서버에 알렸으므로 그 토큰은 더 쓸 수 없다.
    tokens.token = old;
    expect((await repo.signInState()).unwrap().user, isNull);
  });

  test('server error on /me → server 실패, 토큰은 그대로', () async {
    await server.signIn(AuthProvider.kakao);
    final saved = tokens.token;
    server.faults.fail('GET', '/v1/me', reason: FailureReason.server);
    expect(
      (await repo.signInState()).failureOrNull?.reason,
      FailureReason.server,
    );
    expect(tokens.token, saved); // 500은 토큰을 지우지 않는다
  });

  group('토큰 저장소가 던져도 저장소는 던지지 않는다', () {
    // 다시 시도해도 고쳐지지 않는 실패라 '연결 안 됨'에 가두지 않고 다시 로그인하게 한다.
    test('못 읽으면 세션이 없는 것으로 보고(로그아웃 상태) 토큰 지우기를 시도한다', () async {
      await server.signIn(AuthProvider.kakao);
      tokens.failRead = true;

      final res = await repo.signInState();

      expect(res.failureOrNull, isNull);
      expect(res.unwrap(), const SignInState.signedOut());
      expect(server.faults.count('GET', '/v1/me'), 0);
      tokens.failRead = false;
      expect(tokens.token, isNull);
    });

    test('못 쓰면 signIn → unknown 실패', () async {
      tokens.failWrite = true;
      final res = await repo.signIn(AuthProvider.kakao);
      expect(res.failureOrNull?.reason, FailureReason.unknown);
    });

    // 로그인 상태로 남는 세션은 서버에서도 살아 있어야 한다. 서버에 먼저 알리면 다음 요청에서 만료로 튕긴다.
    test('못 지우면 signOut → unknown 실패이고, 서버에 알리지 않아 세션은 그대로 쓸 수 있다', () async {
      await server.signIn(AuthProvider.kakao);
      tokens.failClear = true;
      final res = await repo.signOut();
      expect(res.failureOrNull?.reason, FailureReason.unknown);
      expect(tokens.token, isNotNull);
      expect(server.faults.count('POST', '/v1/auth/logout'), 0);
      tokens.failClear = false;
      expect((await repo.signInState()).unwrap().user, testUser);
    });
  });

  // 서버 세션은 만료로 끝난다. 사용자가 원한 것은 이 기기에서 로그아웃하는 것이다.
  test('서버 로그아웃이 실패해도 로컬 토큰을 지웠으면 signOut은 성공이다', () async {
    await server.signIn(AuthProvider.kakao);
    server.faults.fail('POST', '/v1/auth/logout', reason: FailureReason.server);
    expect((await repo.signOut()).failureOrNull, isNull);
    expect(tokens.token, isNull);
  });

  group('deleteAccount', () {
    test('서버의 계정을 지우고 이 기기의 토큰도 지운다. 만료로 알리지 않는다', () async {
      await server.seed(profile: noIncomeProfile);
      final old = tokens.token;
      var expired = 0;
      repo.sessionEnded.listen((_) => expired++);

      expect((await repo.deleteAccount()).failureOrNull, isNull);

      expect(tokens.token, isNull);
      expect(expired, 0);
      await server.signIn(AuthProvider.kakao);
      expect(tokens.token, isNot(old));
      expect((await server.profiles.current()).unwrap(), isNull);
    });

    // 로그아웃과 다르다: 서버에서 지우지 못했으면 계정이 남아 있으므로 로그인도 그대로다.
    test('서버가 지우지 못하면 그 실패를 돌려주고 토큰은 그대로다', () async {
      await server.signIn(AuthProvider.kakao);
      final saved = tokens.token;
      for (final reason in [FailureReason.offline, FailureReason.server]) {
        server.faults.fail('DELETE', '/v1/me', reason: reason, times: 1);
        expect((await repo.deleteAccount()).failureOrNull?.reason, reason);
        expect(tokens.token, saved);
      }
      expect((await repo.signInState()).unwrap().user, testUser);
    });

    // 계정은 이미 없다. 남은 토큰은 서버가 거부하므로 다음에 켤 때 지워진다.
    test('계정을 지운 뒤 기기의 토큰을 못 지워도 성공이다', () async {
      await server.signIn(AuthProvider.kakao);
      tokens.failClear = true;
      expect((await repo.deleteAccount()).failureOrNull, isNull);
      tokens.failClear = false;
      expect((await repo.signInState()).unwrap().user, isNull);
      expect(tokens.token, isNull);
    });

    // 응답을 잃으면 계정이 남아 있는지 물어 정한다. 화면까지의 동작은 account_delete_page_test가 본다.
    test('계정을 지운 뒤 남은 토큰이 거부되면 만료가 아니라 탈퇴로 알린다', () async {
      await server.signIn(AuthProvider.kakao);
      tokens.failClear = true;
      await repo.deleteAccount();
      final ended = expectLater(
        repo.sessionEnded,
        emits(SignOutReason.accountDeleted),
      );
      await server.categories.getAll();
      await ended;
    });

    group('응답을 잃으면', () {
      test('계정이 없으면 성공이고, 만료가 아니라 탈퇴로 알린다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults.loseResponse('DELETE', '/v1/me');
        final ended = <SignOutReason>[];
        repo.sessionEnded.listen(ended.add);

        expect((await repo.deleteAccount()).failureOrNull, isNull);

        expect(tokens.token, isNull);
        await pumpEventQueue();
        expect(ended, [SignOutReason.accountDeleted]);
      });

      test('계정이 남아 있으면 반영되지 않은 실패다. 나중에 거부되면 만료다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults.fail(
          'DELETE',
          '/v1/me',
          reason: FailureReason.timeout,
          times: 1,
        );

        final failure = (await repo.deleteAccount()).failureOrNull;

        expect(failure?.reason, FailureReason.timeout);
        expect(failure?.mayHaveApplied, isFalse);
        tokens.token = 'garbage';
        expect(
          (await repo.signInState()).unwrap(),
          const SignInState.signedOut(SignOutReason.expired),
        );
      });

      test('묻지도 못하면 반영됐을 수 있는 실패다. 나중에 거부되면 탈퇴다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..loseResponse('DELETE', '/v1/me')
          ..fail('GET', '/v1/me', times: 1);

        final failure = (await repo.deleteAccount()).failureOrNull;

        expect(failure?.reason, FailureReason.offline);
        expect(failure?.mayHaveApplied, isTrue);
        expect(tokens.token, isNotNull);
        expect(
          (await repo.signInState()).unwrap(),
          const SignInState.signedOut(SignOutReason.accountDeleted),
        );
      });

      // 지난번 탈퇴가 됐는지 아직 모른다. 이번 요청이 서버에 닿지 못했다고 '탈퇴하지 못했다'고 하지 않는다.
      test('모르는 채 다시 시도한 탈퇴가 서버에 닿지 못하면 여전히 모른다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..loseResponse('DELETE', '/v1/me')
          ..fail('GET', '/v1/me', times: 2);
        await repo.deleteAccount();
        server.faults.fail('DELETE', '/v1/me', times: 1);

        final failure = (await repo.deleteAccount()).failureOrNull;

        expect(failure?.mayHaveApplied, isTrue);
      });

      test('모르는 채 다시 로그인하면 새 세션의 만료는 만료다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..loseResponse('DELETE', '/v1/me')
          ..fail('GET', '/v1/me', times: 1);
        await repo.deleteAccount();

        await server.signIn(AuthProvider.kakao);
        tokens.token = 'garbage';

        expect(
          (await repo.signInState()).unwrap(),
          const SignInState.signedOut(SignOutReason.expired),
        );
      });

      // 토큰 없이 물으면 계정이 있어도 401이다.
      test('그 전에 세션이 만료돼 물을 수 없으면 탈퇴했다고 하지 않는다', () async {
        await server.signIn(AuthProvider.kakao);
        final sent = server.faults.hold('DELETE', '/v1/me');
        server.faults.fail(
          'DELETE',
          '/v1/me',
          reason: FailureReason.timeout,
          times: 1,
        );
        final deleting = repo.deleteAccount();
        await pumpEventQueue();
        await server.expireSession();
        sent.complete();

        expect((await deleting).failureOrNull?.mayHaveApplied, isTrue);
      });

      test('토큰을 읽지 못해 물을 수 없으면 탈퇴했다고 하지 않고 만료로 알린다', () async {
        await server.signIn(AuthProvider.kakao);
        final sent = server.faults.hold('DELETE', '/v1/me');
        server.faults.fail(
          'DELETE',
          '/v1/me',
          reason: FailureReason.timeout,
          times: 1,
        );
        final ended = <SignOutReason>[];
        repo.sessionEnded.listen(ended.add);
        final deleting = repo.deleteAccount();
        await pumpEventQueue();
        tokens.failRead = true;
        sent.complete();

        expect((await deleting).failureOrNull?.mayHaveApplied, isTrue);
        await pumpEventQueue();
        expect(ended, [SignOutReason.expired]);
      });

      test('모르는 채 쓰다가 토큰을 읽지 못하면 탈퇴가 아니라 만료다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..loseResponse('DELETE', '/v1/me')
          ..fail('GET', '/v1/me', times: 1);
        await repo.deleteAccount();
        final ended = expectLater(
          repo.sessionEnded,
          emits(SignOutReason.expired),
        );

        tokens.failRead = true;
        await server.categories.getAll();

        await ended;
      });

      test('모르던 계정이 남아 있는 것을 확인하면, 나중에 거부될 때는 만료다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..fail('DELETE', '/v1/me', reason: FailureReason.timeout, times: 1)
          ..fail('GET', '/v1/me', times: 1);
        await repo.deleteAccount();
        expect((await repo.signInState()).unwrap().user, isNotNull);
        final ended = expectLater(
          repo.sessionEnded,
          emits(SignOutReason.expired),
        );

        await server.expireSession();

        await ended;
      });

      test('모르는 채 다시 시도하면 계정이 있는지 먼저 묻고, 있으면 다시 지운다', () async {
        await server.signIn(AuthProvider.kakao);
        server.faults
          ..fail('DELETE', '/v1/me', reason: FailureReason.timeout, times: 1)
          ..fail('GET', '/v1/me', times: 1);
        await repo.deleteAccount();

        expect((await repo.deleteAccount()).failureOrNull, isNull);

        expect(server.faults.count('DELETE', '/v1/me'), 1);
        expect(tokens.token, isNull);
      });
    });

    // 탈퇴와 상관없이 세션이 끝나 있었다. 계정이 지워졌다고 하지 않는다.
    test('탈퇴 요청이 처음부터 거부되면 탈퇴가 아니라 만료다', () async {
      await server.signIn(AuthProvider.kakao);
      tokens.token = 'garbage';
      final ended = expectLater(
        repo.sessionEnded,
        emits(SignOutReason.expired),
      );
      expect(
        (await repo.deleteAccount()).failureOrNull?.reason,
        FailureReason.unauthorized,
      );
      await ended;
      expect(server.faults.count('GET', '/v1/me'), 0);
    });
  });
}

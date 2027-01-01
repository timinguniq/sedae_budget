import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/route/custom_route.dart';

void main() {
  const user = AsyncData(
    SignInState.signedIn(
      AuthUser(provider: AuthProvider.kakao, nickname: '카카오 사용자'),
    ),
  );
  const noUser = AsyncData(SignInState.signedOut());
  const profile = AsyncData<UserProfile?>(
    UserProfile(ageGroup: AgeGroup.thirties, monthlyIncome: 3000000),
  );
  const noProfile = AsyncData<UserProfile?>(null);
  const offline = AsyncError<Never>(
    ResultFailure(ErrorResult(reason: FailureReason.offline, message: '')),
    StackTrace.empty,
  );

  group('SessionGate.of', () {
    test('인증을 확인하는 중이면 확인 중', () {
      expect(
        SessionGate.of(const AsyncLoading(), const AsyncLoading()),
        SessionGate.checking,
      );
    });
    test('인증 확인에 실패하면 로그아웃이 아니라 연결 안 됨', () {
      expect(SessionGate.of(offline, noProfile), SessionGate.unreachable);
    });
    test('사용자가 없거나 만료됐으면 로그아웃', () {
      const expired = AsyncData(SignInState.signedOut(SignOutReason.expired));
      expect(SessionGate.of(noUser, noProfile), SessionGate.signedOut);
      expect(SessionGate.of(expired, noProfile), SessionGate.signedOut);
    });
    test('프로필을 확인하는 중이면 확인 중', () {
      expect(SessionGate.of(user, const AsyncLoading()), SessionGate.checking);
    });
    test('프로필 조회에 실패하면 프로필 없음이 아니라 연결 안 됨', () {
      expect(SessionGate.of(user, offline), SessionGate.unreachable);
    });
    test('프로필이 없으면 프로필 필요', () {
      expect(SessionGate.of(user, noProfile), SessionGate.needsProfile);
    });
    test('사용자와 프로필이 있으면 준비됨', () {
      expect(SessionGate.of(user, profile), SessionGate.ready);
    });
    // 완료를 확인하기 전에 로그인 화면으로 보내지 않는다.
    test('탈퇴를 마치고 확인하기 전이면 프로필과 상관없이 탈퇴함', () {
      const deleted = AsyncData(
        SignInState.signedOut(SignOutReason.accountDeleted),
      );
      for (final saved in [
        noProfile,
        profile,
        const AsyncLoading<UserProfile?>(),
      ]) {
        expect(SessionGate.of(deleted, saved), SessionGate.accountDeleted);
      }
    });
  });

  group('sessionRedirect', () {
    String? go(SessionGate gate, String location) =>
        sessionRedirect(gate, location);

    test('스플래시는 가드 면제', () {
      for (final gate in SessionGate.values) {
        expect(go(gate, '/splash'), isNull, reason: gate.name);
      }
    });
    // 로그인 화면이 동의를 받는 약관을 로그인 전에도, 온보딩 중에도 읽을 수 있어야 한다.
    test('약관 화면은 가드 면제', () {
      for (final gate in SessionGate.values) {
        expect(go(gate, '/terms'), isNull, reason: gate.name);
      }
    });
    test('확인 중에는 이동시키지 않는다', () {
      expect(go(SessionGate.checking, '/budget'), isNull);
      expect(go(SessionGate.checking, '/unreachable'), isNull);
    });
    test('연결 안 됨 → /unreachable (이미 있으면 유지)', () {
      expect(go(SessionGate.unreachable, '/budget'), '/unreachable');
      expect(go(SessionGate.unreachable, '/login'), '/unreachable');
      expect(go(SessionGate.unreachable, '/unreachable'), isNull);
    });
    test('로그아웃 → /login (이미 있으면 유지)', () {
      expect(go(SessionGate.signedOut, '/budget'), '/login');
      expect(go(SessionGate.signedOut, '/unreachable'), '/login');
      expect(go(SessionGate.signedOut, '/login'), isNull);
    });
    test('프로필 필요 → /onboarding (이미 있으면 유지)', () {
      expect(go(SessionGate.needsProfile, '/budget'), '/onboarding');
      expect(go(SessionGate.needsProfile, '/onboarding'), isNull);
    });
    test('탈퇴함 → /account-deleted (이미 있으면 유지)', () {
      expect(
        go(SessionGate.accountDeleted, '/setting/account-delete'),
        '/account-deleted',
      );
      expect(go(SessionGate.accountDeleted, '/login'), '/account-deleted');
      expect(go(SessionGate.accountDeleted, '/account-deleted'), isNull);
      expect(go(SessionGate.signedOut, '/account-deleted'), '/login');
    });
    test('준비됨 + 게이트 화면 → 홈', () {
      for (final gate in [
        '/login',
        '/onboarding',
        '/unreachable',
        '/account-deleted',
      ]) {
        expect(go(SessionGate.ready, gate), '/budget', reason: gate);
      }
    });
    test('준비됨 + 일반 화면 → 유지', () {
      expect(go(SessionGate.ready, '/budget'), isNull);
      expect(go(SessionGate.ready, '/setting'), isNull);
    });
  });
}

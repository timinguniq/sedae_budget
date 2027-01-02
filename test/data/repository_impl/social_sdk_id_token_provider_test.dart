import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/core.dart';
import 'package:sedae_budget/data/data.dart';
import 'package:sedae_budget/entity/entity.dart';

class _Login implements SocialLogin {
  const _Login(this.answer);

  final String? Function() answer;

  @override
  Future<String?> signIn() async => answer();
}

void main() {
  test('고른 제공자의 SDK로 로그인한다. 그만둔 것과 실패는 구별한다', () async {
    final social = SocialSdkIdTokenProvider({
      AuthProvider.kakao: _Login(() => 'token'),
      AuthProvider.naver: _Login(() => null),
      AuthProvider.google: _Login(() => throw StateError('키가 없다')),
    });
    expect((await social.idToken(AuthProvider.kakao)).unwrap(), 'token');
    for (final (provider, reason) in [
      (AuthProvider.naver, FailureReason.canceled),
      (AuthProvider.google, FailureReason.unknown),
      (AuthProvider.apple, FailureReason.unknown), // 연결하지 않은 곳
    ]) {
      final failure = (await social.idToken(provider)).failureOrNull;
      expect(failure?.reason, reason);
    }
  });
}

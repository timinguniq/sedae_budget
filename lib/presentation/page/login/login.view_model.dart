import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/domain/domain.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/service/dependency_provider.dart';

/// 로그인 상태. 오류는 "세션을 확인하지 못함"(서버에 닿지 못함 등)만 뜻한다.
class AuthNotifier extends AsyncNotifier<SignInState> {
  AuthRepository get _auth => ref.read(authRepositoryProvider);

  @override
  Future<SignInState> build() async {
    final ended = _auth.sessionEnded.listen((reason) {
      // 이미 로그아웃됐으면 늦게 온 알림이 그 이유(탈퇴 완료 등)를 덮지 않는다.
      if (state.value is SignedOut) return;
      state = AsyncData(SignInState.signedOut(reason));
    });
    ref.onDispose(ended.cancel);
    return (await _auth.signInState()).unwrap();
  }

  /// 소셜 로그인 → 서버 세션. 실패하면 로그아웃 상태 그대로 두고 실패를 돌려준다(화면이 문구를 띄운다).
  Future<Result<AuthUser>> signIn(AuthProvider provider) async {
    final res = await _auth.signIn(provider);
    if (res is Success<AuthUser>) {
      state = AsyncData(SignInState.signedIn(res.data));
    }
    return res;
  }

  /// 이 기기의 세션을 끝낸다. 서버가 응답하지 않아도 로그아웃되지만, 기기에서 토큰을 지우지 못하면
  /// 로그인 상태로 두고 실패를 돌려준다(화면이 문구를 띄운다). 그대로 로그아웃으로 보이면 다음 실행에 다시 로그인된다.
  Future<Result<void>> signOut() =>
      _endWith(const SignInState.signedOut(), _auth.signOut);

  /// 회원 탈퇴. 성공하면 탈퇴를 알려야 하는 로그아웃 상태가 된다(세션 게이트가 완료 화면으로 보낸다).
  /// 실패하면 로그인 상태로 두고 실패를 돌려준다(화면이 문구를 띄운다).
  Future<Result<void>> deleteAccount() => _endWith(
    const SignInState.signedOut(SignOutReason.accountDeleted),
    _auth.deleteAccount,
  );

  Future<Result<void>> _endWith(
    SignInState ended,
    Future<Result<void>> Function() end,
  ) async {
    final res = await end();
    if (res.failureOrNull == null) state = AsyncData(ended);
    return res;
  }

  /// 탈퇴 완료를 사용자가 확인했다.
  void confirmDeleted() => state = const AsyncData(SignInState.signedOut());

  /// 세션을 확인하지 못했을 때 다시 확인한다.
  void retry() => ref.invalidateSelf();
}

final authProvider = AsyncNotifierProvider<AuthNotifier, SignInState>(
  AuthNotifier.new,
);

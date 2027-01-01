import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sedae_budget/entity/auth/auth_user.dart';

part 'sign_in_state.freezed.dart';

/// 사용자가 시키지 않았는데(만료) 또는 되돌릴 수 없게(탈퇴) 로그아웃돼, 이유를 알려야 하는 것.
enum SignOutReason {
  /// 서버가 토큰을 거부했거나 기기에서 토큰을 읽지 못했다. 다시 로그인해야 한다.
  expired,

  /// 방금 탈퇴했고 사용자가 아직 확인하지 않았다.
  accountDeleted,
}

/// 로그인 상태. 로그아웃돼 있으면 알려야 할 이유까지가 한 값이다.
@freezed
sealed class SignInState with _$SignInState {
  const SignInState._();

  const factory SignInState.signedIn(AuthUser user) = SignedIn;

  /// [reason]이 null이면 알릴 것이 없다(로그인한 적 없음·직접 로그아웃·이유를 확인함).
  const factory SignInState.signedOut([SignOutReason? reason]) = SignedOut;

  /// 로그인한 사용자. 로그아웃돼 있으면 null.
  AuthUser? get user => switch (this) {
    SignedIn(:final user) => user,
    SignedOut() => null,
  };
}

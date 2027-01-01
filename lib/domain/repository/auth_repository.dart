import 'package:sedae_budget/entity/entity.dart';

/// 서버 세션 인증. 토큰 보관은 구현체 소관.
abstract class AuthRepository {
  /// 지금 로그인 상태. 저장된 세션이 없거나 기기에서 읽지 못하면 로그아웃이고(읽지 못한 세션은 버린다),
  /// 서버가 저장된 세션을 거부하면 이유가 있는 로그아웃이다(이때 [sessionEnded]로도 알린다).
  /// 그 밖의 실패(서버에 닿지 못함 등)는 [Result.failure].
  Future<Result<SignInState>> signInState();

  /// [provider]의 소셜 id_token을 받아 서버 세션으로 교환하고 사용자를 돌려준다.
  /// 소셜 쪽에서 토큰을 못 받으면 서버를 부르지 않고 그 실패를 그대로 돌려준다.
  Future<Result<AuthUser>> signIn(AuthProvider provider);

  /// 이 기기의 세션을 끝낸다. 서버에도 알리지만 서버가 응답하지 않아도 성공이다(서버 세션은 만료로 끝난다).
  /// 기기에서 토큰을 지우지 못하면 [Result.failure]이고 로그인 상태는 그대로다.
  Future<Result<void>> signOut();

  /// 회원 탈퇴: 서버의 계정과 데이터를 지우고 이 기기의 세션도 끝낸다. 되돌릴 수 없다.
  /// 서버에서 지웠으면 기기에서 토큰을 지우지 못해도 성공이다(남은 토큰은 서버가 거부한다).
  ///
  /// [Result.failure]면 로그인 상태는 그대로다. 응답을 잃으면 계정이 남아 있는지 서버에 물어보고 정하며,
  /// 묻지도 못해 지워졌는지 모르는 실패만 [ErrorResult.mayHaveApplied]가 true다. 그 뒤에 서버가 토큰을 거부하면
  /// 탈퇴된 것으로 본다(다시 부르면 성공이고, 쓰는 중이면 [sessionEnded]가 탈퇴로 알린다).
  /// [signInState]나 다시 부른 탈퇴가 계정이 남아 있는 것을 확인하면 모르는 것이 끝난다.
  Future<Result<void>> deleteAccount();

  /// 사용자가 로그아웃하지 않았는데 세션이 끝났다: 서버가 저장된 토큰을 거부했다(만료·폐기, 또는 됐는지 몰랐던 탈퇴).
  /// 앱을 켤 때 세션을 확인하다가도, 쓰는 중에도 알린다. 쓰는 중에 기기에서 세션을 읽지 못해도 만료다.
  /// 알릴 때는 로컬 토큰 지우기를 이미 시도했다.
  Stream<SignOutReason> get sessionEnded;
}

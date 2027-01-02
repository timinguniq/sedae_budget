import 'package:sedae_budget/entity/entity.dart';

/// 소셜 로그인을 하고, 서버가 누구인지 확인하는 데 쓸 값을 받는 자리. 이름은 id_token이지만 제공자마다 다르다
/// (docs/api-contract.md). 사용자가 그만두면 [FailureReason.canceled]다.
abstract class SocialIdTokenProvider {
  Future<Result<String>> idToken(AuthProvider provider);
}

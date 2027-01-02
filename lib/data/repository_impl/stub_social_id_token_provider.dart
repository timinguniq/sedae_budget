import 'package:sedae_budget/domain/domain.dart';
import 'package:sedae_budget/entity/entity.dart';

/// Stub 서버에 보낼 자리표시 토큰. Stub 서버는 값을 검사하지 않는다.
class StubSocialIdTokenProvider implements SocialIdTokenProvider {
  @override
  Future<Result<String>> idToken(AuthProvider provider) async =>
      Result.success('stub-id-token:${provider.name}');
}

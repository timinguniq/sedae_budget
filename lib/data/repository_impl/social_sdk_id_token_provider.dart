import 'package:sedae_budget/core/social_login/social_login.dart';
import 'package:sedae_budget/core/util/logger/custom_logger.dart';
import 'package:sedae_budget/domain/domain.dart';
import 'package:sedae_budget/entity/entity.dart';

final _logger = CustomLogger.create(tag: 'social');

/// 소셜 SDK로 로그인한다. 제공자마다 어느 SDK를 쓸지는 조립하는 곳이 정한다.
class SocialSdkIdTokenProvider implements SocialIdTokenProvider {
  const SocialSdkIdTokenProvider(this._logins);

  final Map<AuthProvider, SocialLogin> _logins;

  @override
  Future<Result<String>> idToken(AuthProvider provider) async {
    try {
      final token = await _logins[provider]!.signIn();
      if (token != null) return Result.success(token);
      return const Result.failure(
        ErrorResult(reason: FailureReason.canceled, message: ''),
      );
    } catch (e, s) {
      _logger.e('${provider.label} 로그인 SDK가 실패했어요', error: e, stackTrace: s);
      return const Result.failure(
        ErrorResult(reason: FailureReason.unknown, message: ''),
      );
    }
  }
}

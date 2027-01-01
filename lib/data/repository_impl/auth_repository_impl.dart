import 'package:sedae_budget/core/http_client/session.dart';
import 'package:sedae_budget/core/util/logger/custom_logger.dart';
import 'package:sedae_budget/data/data_source/remote/auth_api.dart';
import 'package:sedae_budget/data/dto/login_dto.dart';
import 'package:sedae_budget/data/repository_impl/api_call.dart';
import 'package:sedae_budget/domain/domain.dart';
import 'package:sedae_budget/entity/entity.dart';

final _logger = CustomLogger.create(tag: 'auth');

/// 서버 세션 인증. 소셜 id_token은 [SocialIdTokenProvider]에서 받아 서버 세션으로 바꾸고,
/// 받은 토큰의 보관·요청 헤더·401·저장소 실패는 [Session]이 맡는다.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._api, this._session, this._social);

  final AuthApi _api;
  final Session _session;
  final SocialIdTokenProvider _social;

  /// 탈퇴를 보냈는데 지워졌는지 모른다. 그동안 서버가 토큰을 거부하면 만료가 아니라 탈퇴된 것이다.
  bool _mayBeDeleted = false;

  SignOutReason get _rejected =>
      _mayBeDeleted ? SignOutReason.accountDeleted : SignOutReason.expired;

  @override
  Stream<SignOutReason> get sessionEnded =>
      _session.expired.map((_) => _rejected);

  @override
  Future<Result<SignInState>> signInState() async {
    if (!await _session.isActive) {
      return const Result.success(SignInState.signedOut());
    }
    return guardApi<SignInState>(
      () async => SignInState.signedIn((await _api.me()).toEntity()),
      recover: (f) => f.reason == FailureReason.unauthorized
          ? Result.success(SignInState.signedOut(_rejected))
          : null,
    );
  }

  @override
  Future<Result<AuthUser>> signIn(AuthProvider provider) async {
    final idToken = await _social.idToken(provider);
    final socialFailure = idToken.failureOrNull;
    if (socialFailure != null) return Result.failure(socialFailure);
    final res = await guardApi(() async {
      final login = await _api.login(
        LoginRequestDto(provider: provider, idToken: idToken.unwrap()),
      );
      return (token: login.accessToken, user: login.user.toEntity());
    });
    final failure = res.failureOrNull;
    if (failure != null) return Result.failure(failure);
    final session = res.unwrap();
    final started = (await _session.start(session.token)).failureOrNull;
    if (started != null) return Result.failure(started);
    _mayBeDeleted = false; // 새 세션이다
    return Result.success(session.user);
  }

  @override
  Future<Result<void>> signOut() => _session.end(
    tellServer: (authorization) async {
      // 서버가 응답하지 않아도 이 기기의 세션은 이미 끝났다.
      final server = (await guardApi(
        () => _api.logout(authorization),
      )).failureOrNull;
      if (server != null) {
        _logger.w('서버에 로그아웃을 알리지 못했어요(${server.reason.name}). 서버 세션은 만료로 끝나요');
      }
    },
  );

  @override
  Future<Result<void>> deleteAccount() async {
    final failure = (await guardApi(_api.deleteMe)).failureOrNull;
    if (failure != null) {
      if (failure.mayHaveApplied) _mayBeDeleted = true;
      if (!_mayBeDeleted) return Result.failure(failure);
      // 이번에든 지난번에든 응답을 잃었다. 계정이 남아 있는지 물어본다.
      final check = (await guardApi(_api.me)).failureOrNull;
      if (check == null) {
        _mayBeDeleted = false;
        return Result.failure(
          ErrorResult(reason: failure.reason, message: failure.message),
        );
      }
      if (check.reason != FailureReason.unauthorized) {
        return Result.failure(
          ErrorResult(
            reason: check.reason,
            message: check.message,
            mayHaveApplied: true,
          ),
        );
      }
    }
    // 계정은 이미 없다. 기기에서 토큰을 못 지워도(Session이 로그를 남긴다) 서버가 그 토큰을 거부한다.
    await _session.end();
    return const Result.success(null);
  }
}

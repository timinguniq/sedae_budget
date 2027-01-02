/// 소셜 SDK 하나로 로그인하는 자리.
abstract interface class SocialLogin {
  /// 서버가 누구인지 확인하는 데 쓸 값. 무엇인지는 SDK마다 다르다(docs/api-contract.md).
  /// 사용자가 그만두면 null이고, 그 밖의 실패(키 없음·SDK 오류)는 던진다.
  Future<String?> signIn();
}

/// 빌드할 때 넣은 키 [value]. 없으면 무엇이 없는지 말하고 멈춘다(SDK는 빈 키로 부르면 앱을 죽이기도 한다).
String requireKey(String name, String value) => value.isNotEmpty
    ? value
    : throw StateError(
        '$name이 비어 있어요. social.env에 적어 주세요(docs/social-login.md).',
      );

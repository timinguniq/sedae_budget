# 소셜 로그인 키 준비

앱과 서버 코드는 네 곳(카카오·네이버·Google·Apple)을 모두 지원한다. 남은 일은 개발자 콘솔에 앱을 등록하고 받은 값을 넣는 것이다.
무엇을 주고받는지는 `docs/api-contract.md`의 "로그인"에 있다.

| 앱 정보 | 값 |
|---|---|
| Android 패키지 이름 · iOS 번들 ID | `com.devjj.platform.sedae` |
| 네이버 iOS URL scheme | `sedaebudgetnaver` |

## 값을 넣는 곳

- **앱**: 저장소 루트의 `social.env`. `social.env.example`을 복사해 채운다. Git에는 올라가지 않는다(`.gitignore`의 `*.env`).
  Dart·Android·iOS가 이 파일 하나를 읽는다. 실행과 빌드에는 `--dart-define-from-file=social.env`를 붙인다.
  `이름=값`만 적는다. `#` 주석이나 따옴표를 넣으면 iOS 빌드가 깨진다.
- **서버**: 맥 미니의 `infra/sedae-budget/.env`. 서버 저장소 README의 "소셜 로그인"을 따른다.
- 어드민 키, `.p8` 키는 **서버에만** 둔다. 앱에 넣지 않는다.

| 콘솔에서 받는 값 | 앱 `social.env` | 서버 `.env` |
|---|---|---|
| 카카오 네이티브 앱 키 | `KAKAO_NATIVE_APP_KEY` | `KAKAO_APP_KEY` |
| 카카오 어드민 키 | | `KAKAO_ADMIN_KEY` |
| 네이버 Client ID | `NAVER_CLIENT_ID` | `NAVER_CLIENT_ID` |
| 네이버 Client Secret | `NAVER_CLIENT_SECRET` | `NAVER_CLIENT_SECRET` |
| Google **웹** 클라이언트 ID | `GOOGLE_SERVER_CLIENT_ID` | `GOOGLE_CLIENT_ID` |
| Google iOS 클라이언트 ID | `GOOGLE_IOS_CLIENT_ID` | |
| 위 iOS ID를 뒤집은 것(`com.googleusercontent.apps.…`) | `GOOGLE_IOS_REVERSED_CLIENT_ID` | |
| Apple 번들 ID | | `APPLE_CLIENT_ID` |
| Apple 팀 ID · 키 ID · `.p8` 내용 | | `APPLE_TEAM_ID` · `APPLE_KEY_ID` · `APPLE_PRIVATE_KEY` |

네 곳을 한꺼번에 할 필요는 없다. 서버는 `SOCIAL_LOGIN`에 적은 곳만 켠다. 다만 앱의 로그인 화면에는 네 버튼이 모두 있으므로, 출시 전에는 모두 켜야 한다.

## 서명 지문

Android의 카카오와 Google은 앱의 서명으로 우리 앱인지 알아본다. 아래 세 서명의 지문을 **모두** 등록한다. 빠지면 그 빌드에서만 로그인이 안 된다.

1. 개발용: `~/.android/debug.keystore`(비밀번호 `android`)
2. 업로드용: 출시할 때 만드는 키스토어
3. **Play 앱 서명**: Play Console의 앱 무결성 화면에 나오는 지문. 스토어에서 받은 앱은 이 서명이다

```bash
# Google이 쓰는 SHA-1
keytool -list -v -keystore <키스토어> -alias <별칭>
# 카카오가 쓰는 키 해시
keytool -exportcert -keystore <키스토어> -alias <별칭> | openssl sha1 -binary | openssl base64
```

Play 앱 서명은 키스토어가 없으므로 콘솔에 나온 SHA-1을 키 해시로 바꾼다: `echo <SHA-1> | xxd -r -p | openssl base64`

## 1. 카카오 (developers.kakao.com)

1. 앱을 만들고 네이티브 앱 키와 어드민 키를 받는다.
2. Android 플랫폼에 패키지 이름과 키 해시를, iOS 플랫폼에 번들 ID를 등록한다.
3. 카카오 로그인을 켜고 **OpenID Connect도 켠다.** 꺼져 있으면 id_token이 오지 않아 로그인이 실패한다.
4. 동의 항목에서 닉네임을 켠다.

## 2. 네이버 (developers.naver.com)

1. 네이버 로그인 API로 애플리케이션을 등록한다. 제공 정보는 별명만 고른다.
2. 환경에 Android(패키지 이름)와 iOS(URL scheme `sedaebudgetnaver`)를 넣는다.
3. 검수 전에는 등록한 테스트 계정만 로그인할 수 있다. 출시 전에 검수를 받는다.

## 3. Google (console.cloud.google.com)

1. 프로젝트의 OAuth 동의 화면을 만든다. 범위는 기본값(`openid`, `email`, `profile`)이면 된다. 출시 전에 "프로덕션"으로 게시한다.
2. 클라이언트 ID를 만든다.
   - **웹**: 서버가 확인하는 ID다. 이것을 `GOOGLE_SERVER_CLIENT_ID`에 넣는다.
   - **Android**: 패키지 이름과 SHA-1. 서명마다 하나씩 만든다. 받은 ID는 어디에도 넣지 않는다.
   - **iOS**: 번들 ID.

Android는 등록이 틀려도 "취소"로 알린다. 계정을 골랐는데 아무 일도 없으면 디버그 로그의 `google` 줄을 본다.

## 4. Apple (developer.apple.com)

1. App ID `com.devjj.platform.sedae`에 Sign in with Apple을 켠다.
2. Keys에서 Sign in with Apple용 키를 만들어 `.p8`을 받는다. **한 번만 받을 수 있다.**
3. Xcode에서 `ios/Runner.xcworkspace`를 열고 Runner의 서명 팀을 고른다. 권한(`Runner.entitlements`)은 이미 들어 있다.

## 순서

서버가 시험 모드(`SOCIAL_LOGIN=test`)인 동안에는 아무 토큰이나 받는다. 진짜로 바꿀 때는 아래 순서를 지킨다.

1. 콘솔에 등록하고 앱의 `social.env`를 채운다.
2. 서버의 DB를 받아 두고(`pg_dump`) 비운다. 시험하는 동안 만든 계정은 진짜 로그인과 이어지지 않는다.
3. 서버 `.env`에 값을 넣고 배포한다.
4. 앱을 실행해 네 곳 모두 로그인·로그아웃·탈퇴를 확인한다. 탈퇴한 뒤에는 각 서비스의 "연결된 앱"에서 사라졌는지 본다
   (Google은 남아 있다. 받은 권한이 없어 끊을 것이 없다).

```bash
flutter run --dart-define-from-file=social.env
```

키 없이 화면만 볼 때는 `flutter run --dart-define=env=local`로 실행한다. 서버와 소셜 로그인을 모두 앱 안의 Stub이 대신한다.

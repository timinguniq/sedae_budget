# 출시 준비

코드로 할 수 있는 것은 되어 있다. 남은 것은 계정과 비밀값이 필요한 일이고, 아래 순서대로 한다.
비밀값(`social.env`, `android/key.properties`, 키스토어, Firebase 파일)은 Git에 올라가지 않는다. 따로 보관한다.

## 1. 소셜 로그인

`docs/social-login.md`를 따른다. 콘솔 등록, 앱의 `social.env`, 서버의 `.env`, 서버 DB 비우기가 들어 있다.
네이버 검수와 Google 동의 화면 게시는 시간이 걸리므로 먼저 신청한다.

## 2. Android 서명

1. 업로드 키를 만든다. 잃어버리면 Play Console에 재설정을 요청해야 하므로 저장소 밖에 두고 백업한다.
   ```bash
   keytool -genkeypair -v -keystore ~/sedae-budget-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
   ```
2. `android/key.properties`를 만든다. 경로는 절대 경로로 적는다.
   ```properties
   storeFile=/Users/<이름>/sedae-budget-upload.jks
   storePassword=<비밀번호>
   keyAlias=upload
   keyPassword=<비밀번호>
   ```
3. Play Console에서 Play 앱 서명을 켠다. 그때 나오는 지문도 카카오와 Google에 등록한다(`docs/social-login.md`의 "서명 지문").

`key.properties`가 없으면 디버그 서명으로 빌드된다. 기기에서 시험할 수는 있지만 스토어가 받지 않는다.

## 3. 광고 (AdMob)

1. **앱 오프닝** 광고 단위를 만들어 `lib/core/ads/ad_unit_ids.dart`의 `_appOpen`에 적는다. 비어 있는 동안에는 띄우지 않는다.
   이전의 전면 광고 단위는 더 쓰지 않는다.
2. iOS 앱을 AdMob에 따로 등록한다. 지금은 Android의 앱 ID와 단위를 같이 쓰고 있다. 받은 앱 ID는 `ios/Runner/Info.plist`의
   `GADApplicationIdentifier`에, 단위는 `ad_unit_ids.dart`에서 플랫폼으로 나눠 적는다.

iOS에서는 추적 허용을 묻지 않는다. 그래서 IDFA를 쓰지 않고, 개인정보처리방침에도 적지 않았다. 맞춤 광고를 위해 물으려면 둘 다 바꾼다.

## 4. Firebase

오류 기록, 이용 통계, 점검·업데이트 안내에 쓴다. 설정 파일이 없으면 셋 다 꺼진 채로 앱이 켜진다.

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --platforms=android,ios --android-package-name=com.devjj.platform.sedae --ios-bundle-id=com.devjj.platform.sedae
```

- 이 명령이 바꾼 Gradle·Xcode 설정은 커밋한다. 그 뒤로는 `google-services.json`과 `GoogleService-Info.plist`가 없는 곳에서 앱이 빌드되지 않는다.
- 앱을 켜서 로그에 `Firebase unavailable`이 없는지 본다.
- 앱과 블로그의 개인정보처리방침에 더한다: 수집 항목에 "앱 사용 · 자동 · 오류 기록, 이용 통계", 처리 위탁에 "Google LLC · 오류 기록과 이용 통계(Firebase)".

## 5. 약관과 개인정보처리방침

본문은 `asset/legal/legal_content.json`이다. 법률 검토를 받지 않은 글이다.

- 시행일을 출시하는 날로 바꾼다. 앱의 `effectiveDate`와 블로그 글의 시행일을 함께 바꾼다.
- 스토어에 적는 주소는 둘이다. Play가 둘 다, App Store가 개인정보처리방침을 요구한다.
  - 개인정보처리방침: `https://blog.devjj.co.kr/sedae-budget-privacy/`
  - 탈퇴 요청(Play의 계정 삭제 URL): `https://blog.devjj.co.kr/sedae-budget-account-delete/`
- **앱의 본문을 고치면 블로그의 글도 함께 고친다.** 블로그 글이 더 자세하다. 원본과 올리는 스크립트는 저장소 밖 `~/Documents/deploy/sedae_budget/`에 있다.
- 탈퇴 페이지는 이메일 요청을 본인 확인 뒤 10일 안에 처리한다고 약속한다. 서버에 관리 화면이 없으므로 DB에서 직접 지운다.

## 6. iOS

- Xcode에서 `ios/Runner.xcworkspace`를 열고 서명 팀을 고른다.
- App Store Connect에서 앱을 만들고 개인정보 항목을 채운다.

## 7. 스토어 양식

개인정보처리방침과 같게 적는다: 소셜 계정 식별자, 닉네임, 나이대, 월 소득, 가계부 기록(지출·수입), 접속 기록(IP 주소), 광고 식별자(Android).
약관에서 만 14세 미만은 가입할 수 없다고 했으므로 대상 연령도 그에 맞춘다.

## 8. 빌드와 확인

```bash
flutter build appbundle --no-tree-shake-icons --dart-define-from-file=social.env
flutter build ipa --dart-define-from-file=social.env
```

- 올릴 때마다 `pubspec.yaml`의 `version`에서 `+` 뒤의 빌드 번호를 올린다.
- **릴리스 빌드를 실기기에 깔아 켜 본다.** R8은 릴리스에서만 코드를 지우므로, 테스트와 디버그 빌드가 멀쩡해도 죽을 수 있다(2027-01-02에 실제로 그랬다).
- 네 곳의 로그인·로그아웃·탈퇴, 거래 저장, 다섯 번째 실행의 광고를 확인한다.
- Play의 새 개인 개발자 계정은 비공개 테스트를 먼저 거쳐야 한다.

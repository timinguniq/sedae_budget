import Flutter
import NidThirdPartyLogin

/// 네이버 공식 SDK로 로그인해 refresh token을 준다. Dart의 `NaverLogin`이 부른다.
/// 사용자가 그만두면 nil로, 실패하면 오류로 답한다.
class NaverLogin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "sedae_budget/naver_login", binaryMessenger: registrar.messenger())
    let login = NaverLogin()
    registrar.addMethodCallDelegate(login, channel: channel)
    registrar.addSceneDelegate(login)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "signIn", let keys = call.arguments as? [String: String],
      let clientId = keys["clientId"], let clientSecret = keys["clientSecret"],
      let appName = keys["appName"]
    else { return result(FlutterMethodNotImplemented) }

    // 두 번째부터는 SDK가 무시한다.
    NidOAuth.shared.initialize(
      appName: appName, clientId: clientId, clientSecret: clientSecret,
      urlScheme: "sedaebudgetnaver")  // Info.plist의 CFBundleURLSchemes와 같아야 한다
    NidOAuth.shared.requestLogin { login in
      DispatchQueue.main.async { result(Self.answer(login)) }
    }
  }

  private static func answer(_ login: Result<LoginResult, NidError>) -> Any? {
    switch login {
    case .success(let tokens):
      // 토큰은 서버가 갖는다. 기기에 남은 것은 지운다(네이버 서버에는 알리지 않는다).
      NidOAuth.shared.logout()
      return tokens.refreshToken.tokenString
    case .failure(.clientError(.canceledByUser)):
      return nil
    case .failure(let error):
      return FlutterError(code: "naver", message: error.localizedDescription, details: nil)
    }
  }

  /// 네이버 앱이 로그인을 마치고 우리 앱을 부른다.
  func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) -> Bool {
    contexts.contains { NidOAuth.shared.handleURL($0.url) }
  }
}

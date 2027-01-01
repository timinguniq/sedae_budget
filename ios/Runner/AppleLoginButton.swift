import AuthenticationServices
import Flutter
import UIKit

/// Flutter의 `AppleLoginButton`이 띄우는 iOS 기본 Apple 로그인 버튼.
class AppleLoginButtonFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "sedae_budget/apple_login_button"

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    let params = args as? [String: Any]
    return AppleLoginButtonView(
      dark: params?["dark"] as? Bool ?? false,
      cornerRadius: params?["cornerRadius"] as? Double ?? 0
    )
  }
}

private class AppleLoginButtonView: NSObject, FlutterPlatformView {
  private let button: ASAuthorizationAppleIDButton

  init(dark: Bool, cornerRadius: Double) {
    button = ASAuthorizationAppleIDButton(type: .continue, style: dark ? .white : .black)
    button.cornerRadius = cornerRadius
    // 누르는 것은 위에 덮은 Flutter 위젯이 받는다.
    button.isUserInteractionEnabled = false
  }

  func view() -> UIView { button }
}

import Flutter
import UIKit

/// Flutter의 `AppleLogo`가 띄우는 Apple 로고. iOS에 들어 있는 심볼을 그대로 그린다.
class AppleLogoFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "sedae_budget/apple_logo"

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    let params = args as? [String: Any]
    return AppleLogoView(white: params?["white"] as? Bool ?? false)
  }
}

private class AppleLogoView: NSObject, FlutterPlatformView {
  // "apple.logo"는 iOS 15에 없는 새 이름이라 옛 이름으로 부른다.
  private let logo = UIImageView(image: UIImage(systemName: "applelogo"))

  init(white: Bool) {
    logo.tintColor = white ? .white : .black
    logo.contentMode = .scaleAspectFit
  }

  func view() -> UIView { logo }
}

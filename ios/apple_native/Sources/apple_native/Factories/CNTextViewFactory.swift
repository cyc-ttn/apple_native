import Flutter
import UIKit

/// Makes the platform views of `CNTextView`.
final class CNTextViewFactory: NSObject, FlutterPlatformViewFactory {
  /// The messenger the views' channels use.
  private let messenger: FlutterBinaryMessenger

  /// Creates the factory for [messenger].
  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  /// The codec of the creation arguments.
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  /// Makes one view.
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CNTextViewPlatformView(frame: frame, viewId: viewId, args: args, messenger: messenger)
  }
}

import Flutter
import UIKit
import UniformTypeIdentifiers

/// A `UITextView` that takes images pasted as well as text: from the edit
/// menu's Paste, from a paste suggested by the keyboard, and as image
/// attachments typed in (when it takes attributed text). Each image reaches
/// [onImages] with the path it came by, the text staying plain.
final class CNPastingTextView: UITextView {
  /// Called with the images pasted and the path they came by.
  var onImages: (([UIImage], String) -> Void)?

  /// Offers Paste while the pasteboard holds images, as it does for text.
  /// `hasImages` asks iOS only whether there are some, so no prompt shows.
  override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    if action == #selector(paste(_:)) && UIPasteboard.general.hasImages {
      return true
    }
    return super.canPerformAction(action, withSender: sender)
  }

  /// Takes the pasteboard's images on a paste the user asked for, else
  /// pastes as a text view does.
  override func paste(_ sender: Any?) {
    let board = UIPasteboard.general
    if board.hasImages, let images = board.images, !images.isEmpty {
      onImages?(images, "paste:")
      return
    }
    super.paste(sender)
  }

  /// Takes images handed over as item providers (a drop or a paste that
  /// goes through `pasteConfiguration`), else pastes as a text view does.
  override func paste(itemProviders: [NSItemProvider]) {
    let imageProviders = itemProviders.filter { $0.canLoadObject(ofClass: UIImage.self) }
    if imageProviders.isEmpty {
      super.paste(itemProviders: itemProviders)
      return
    }
    let group = DispatchGroup()
    var images: [UIImage] = []
    for provider in imageProviders {
      group.enter()
      provider.loadObject(ofClass: UIImage.self) { object, _ in
        if let image = object as? UIImage {
          DispatchQueue.main.async { images.append(image) }
        }
        group.leave()
      }
    }
    group.notify(queue: .main) { [weak self] in
      self?.onImages?(images, "itemProviders")
    }
  }
}

/// The platform view of `CNTextView`: a multi-line native text field that
/// reports its text and the images pasted into it over its channel.
final class CNTextViewPlatformView: NSObject, FlutterPlatformView, UITextViewDelegate {
  /// The channel to the Dart widget.
  private let channel: FlutterMethodChannel

  /// The text view shown.
  private let textView = CNPastingTextView()

  /// Creates the view, its text and look from [args].
  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "CupertinoNativeTextView_\(viewId)", binaryMessenger: messenger)
    super.init()

    let dict = args as? [String: Any] ?? [:]
    textView.frame = frame
    textView.text = dict["text"] as? String ?? ""
    textView.font = .systemFont(ofSize: (dict["fontSize"] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 17)
    textView.backgroundColor = .clear
    textView.delegate = self
    if (dict["isDark"] as? NSNumber)?.boolValue == true {
      textView.overrideUserInterfaceStyle = .dark
    }
    let attributed = (dict["attributed"] as? NSNumber)?.boolValue ?? false
    textView.allowsEditingTextAttributes = attributed
    if #available(iOS 18.0, *) {
      textView.supportsAdaptiveImageGlyph = attributed
    }
    textView.pasteConfiguration = UIPasteConfiguration(acceptableTypeIdentifiers: [
      UTType.image.identifier,
      UTType.plainText.identifier,
      UTType.utf8PlainText.identifier,
    ])
    textView.onImages = { [weak self] images, via in self?.send(images, via: via) }

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "setText":
        self.textView.text = (call.arguments as? [String: Any])?["text"] as? String ?? ""
        result(nil)
      case "focus":
        self.textView.becomeFirstResponder()
        result(nil)
      case "unfocus":
        self.textView.resignFirstResponder()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The view Flutter shows.
  func view() -> UIView { textView }

  /// Reports the text as it changes, first taking out any images typed in
  /// as attachments and reporting them as pasted.
  func textViewDidChange(_ textView: UITextView) {
    let attributed = NSMutableAttributedString(attributedString: textView.attributedText)
    var images: [UIImage] = []
    var ranges: [NSRange] = []
    attributed.enumerateAttribute(.attachment, in: NSRange(location: 0, length: attributed.length)) { value, range, _ in
      guard let attachment = value as? NSTextAttachment else { return }
      if let image = attachment.image ?? attachment.fileWrapper?.regularFileContents.flatMap(UIImage.init(data:))
        ?? attachment.contents.flatMap(UIImage.init(data:)) {
        images.append(image)
      }
      ranges.append(range)
    }
    if #available(iOS 18.0, *) {
      attributed.enumerateAttribute(.adaptiveImageGlyph, in: NSRange(location: 0, length: attributed.length)) { value, range, _ in
        guard let glyph = value as? NSAdaptiveImageGlyph else { return }
        if let image = UIImage(data: glyph.imageContent) { images.append(image) }
        ranges.append(range)
      }
    }
    if !ranges.isEmpty {
      for range in ranges.sorted(by: { $0.location > $1.location }) {
        attributed.deleteCharacters(in: range)
      }
      textView.attributedText = attributed
      send(images, via: "attachment")
    }
    channel.invokeMethod("textChanged", arguments: ["text": textView.text ?? ""])
  }

  /// Sends [images] to Dart as PNG bytes, with the path they came by.
  private func send(_ images: [UIImage], via: String) {
    let bytes = images.compactMap { $0.pngData() }.map { FlutterStandardTypedData(bytes: $0) }
    channel.invokeMethod("pastedImages", arguments: ["images": bytes, "via": via])
  }
}

/// Makes `CNTextViewPlatformView`s.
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

import Flutter
import UIKit
import UniformTypeIdentifiers

/// A `UITextView` that takes images pasted as well as text: from the edit
/// menu's Paste and from the keyboard's paste suggestion. An image never
/// lands in the text; it is handed to [onPasting] and [onImages] instead.
final class CNPastingTextView: UITextView {
  /// Called with how many images a paste brings, the moment it happens.
  var onPasting: ((Int) -> Void)?

  /// Called with the images a paste brought and the path they came by.
  var onImages: (([UIImage], String) -> Void)?

  /// Called after each layout pass, so the owner can follow width changes.
  var onLayout: (() -> Void)?

  /// Called when the view joins or leaves a window, so a focus asked for
  /// before it had one can be given.
  var onWindow: (() -> Void)?

  /// Offers Paste while the pasteboard holds images, as it does for text.
  /// `hasImages` asks iOS only whether there are some, so no prompt shows.
  override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    if action == #selector(paste(_:)) && UIPasteboard.general.hasImages {
      return true
    }
    return super.canPerformAction(action, withSender: sender)
  }

  /// Takes the pasteboard's images on a paste the user asked for, else
  /// pastes as a text view does. Reading `images` inside the user's paste
  /// is what lets iOS skip the "Allow Paste?" prompt.
  override func paste(_ sender: Any?) {
    let board = UIPasteboard.general
    if board.hasImages, let images = board.images, !images.isEmpty {
      onPasting?(images.count)
      onImages?(images, "paste:")
      return
    }
    super.paste(sender)
  }

  /// Takes images handed over as item providers (a drop, or a paste that
  /// goes through `pasteConfiguration`), else pastes as a text view does.
  override func paste(itemProviders: [NSItemProvider]) {
    let imageProviders = itemProviders.filter { $0.canLoadObject(ofClass: UIImage.self) }
    if imageProviders.isEmpty {
      super.paste(itemProviders: itemProviders)
      return
    }
    onPasting?(imageProviders.count)
    let group = DispatchGroup()
    let lock = NSLock()
    // Kept in the providers' order, whatever order they load in.
    var loaded = [UIImage?](repeating: nil, count: imageProviders.count)
    for (index, provider) in imageProviders.enumerated() {
      group.enter()
      provider.loadObject(ofClass: UIImage.self) { object, _ in
        lock.lock()
        loaded[index] = object as? UIImage
        lock.unlock()
        group.leave()
      }
    }
    group.notify(queue: .main) { [weak self] in
      self?.onImages?(loaded.compactMap { $0 }, "itemProviders")
    }
  }

  /// Lets the owner measure the text at the new width.
  override func layoutSubviews() {
    super.layoutSubviews()
    onLayout?()
  }

  /// Lets the owner give a focus asked for before there was a window.
  override func didMoveToWindow() {
    super.didMoveToWindow()
    onWindow?()
  }
}

/// Holds the text view at the size Flutter gives the field, and clips it
/// there: the text view itself stays at least as tall as its text.
final class CNTextViewHost: UIView {
  /// Called after each layout pass, so the owner can size the text view.
  var onLayout: (() -> Void)?

  /// Lets the owner size the text view to the new bounds.
  override func layoutSubviews() {
    super.layoutSubviews()
    onLayout?()
  }
}

/// The platform view of `CNTextView`: a multi-line native text field that
/// reports its text, its selection, its height, its focus and the images
/// pasted into it over its channel.
final class CNTextViewPlatformView: NSObject, FlutterPlatformView, UITextViewDelegate {
  /// The channel to the Dart widget.
  private let channel: FlutterMethodChannel

  /// The view Flutter shows and sizes, holding [textView].
  private let host = CNTextViewHost()

  /// The text view shown.
  private let textView = CNPastingTextView()

  /// The height of the text with its padding, as last measured.
  private var contentHeight: CGFloat = 0

  /// Shown over the text view while it is empty, as `UITextView` has no
  /// placeholder of its own.
  private let placeholderLabel = UILabel()

  /// Encodes pasted images off the main thread, one paste at a time, so
  /// the reports reach Dart in the order of the pastes.
  private static let encodeQueue = DispatchQueue(label: "apple_native.CNTextView.encode", qos: .userInitiated)

  /// The fewest lines the field is tall, as Dart sizes it.
  private var minLines = 1

  /// The most lines before the text scrolls; nil to grow without bound.
  private var maxLines: Int?

  /// When set, pasted images are scaled so their longer side is at most
  /// this many pixels.
  private var maxImageSide: Int?

  /// When set, pasted images are encoded as JPEG at this quality, else PNG.
  private var imageQuality: Double?

  /// The width the text was last measured at, so a layout pass that keeps
  /// the width measures nothing.
  private var measuredWidth: CGFloat = -1

  /// The height and line height last reported, so each is sent once.
  private var reported: (height: CGFloat, lineHeight: CGFloat)?

  /// Whether to take the keyboard once the view is in a window.
  private var wantsFocus = false

  /// The text Dart last heard of, set or reported. A selection change is
  /// reported alone only while the text is still this one; one that comes
  /// with an edit, before `textViewDidChange`, goes with the edit's report
  /// instead, so Dart never gets a selection into text it doesn't have.
  private var reportedText = ""

  /// Whether Dart is setting the text and selection, which is not the
  /// user's doing and is not reported back.
  private var settingText = false

  /// Creates the view, its text and look from [args].
  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "CupertinoNativeTextView_\(viewId)", binaryMessenger: messenger)
    super.init()

    let dict = args as? [String: Any] ?? [:]
    host.frame = frame
    // A text view shorter than its text leaves the lines below its bounds
    // unlaid and puts the caret on them at its top-left corner; it is kept
    // as tall as the text instead, and the host clips it to the field.
    host.clipsToBounds = true
    host.addSubview(textView)
    host.onLayout = { [weak self] in self?.layoutTextView() }
    textView.frame = host.bounds
    textView.backgroundColor = .clear
    textView.delegate = self
    // The caller lays out the padding; no system margins on top of it.
    textView.textContainer.lineFragmentPadding = 0
    textView.contentInsetAdjustmentBehavior = .never
    textView.isScrollEnabled = false
    textView.text = dict["text"] as? String ?? ""
    reportedText = textView.text
    // Where Dart starts the caret, which it already knows.
    settingText = true
    select(base: dict["selectionBase"], extent: dict["selectionExtent"])
    settingText = false
    textView.pasteConfiguration = UIPasteConfiguration(acceptableTypeIdentifiers: [
      UTType.image.identifier,
      UTType.plainText.identifier,
      UTType.utf8PlainText.identifier,
    ])
    textView.onPasting = { [weak self] count in
      self?.channel.invokeMethod("pasting", arguments: ["count": count])
    }
    textView.onImages = { [weak self] images, via in self?.encode(images, via: via) }
    textView.onLayout = { [weak self] in self?.layoutChanged() }
    textView.onWindow = { [weak self] in self?.giveWantedFocus() }

    placeholderLabel.numberOfLines = 1
    placeholderLabel.lineBreakMode = .byTruncatingTail
    placeholderLabel.isUserInteractionEnabled = false
    textView.addSubview(placeholderLabel)

    apply(dict)

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "setText":
        self.setText(args["text"] as? String ?? "", base: args["selectionBase"], extent: args["selectionExtent"])
        result(nil)
      case "setConfig":
        self.apply(args)
        result(nil)
      case "focus":
        self.focus()
        result(nil)
      case "unfocus":
        self.wantsFocus = false
        self.textView.resignFirstResponder()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// The view Flutter shows.
  func view() -> UIView { host }

  /// Sizes the text view to the host: as tall as the host while the text
  /// scrolls, else as tall as the text when that is taller, as it is for
  /// the frame before Flutter grows the field or when Flutter's size falls
  /// a fraction short of the text's.
  private func layoutTextView() {
    let bounds = host.bounds
    let height = textView.isScrollEnabled ? bounds.height : max(bounds.height, contentHeight)
    let frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
    if textView.frame != frame { textView.frame = frame }
  }

  // MARK: Config

  /// Applies the look and behaviour Dart sent, at creation or later.
  private func apply(_ dict: [String: Any]) {
    let fontSize = (dict["fontSize"] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 17
    let font = UIFont.systemFont(ofSize: fontSize)
    textView.font = font
    placeholderLabel.font = font
    textView.textColor = (dict["textColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) } ?? .label
    // nil hands the tint back to the view's ancestors: the accent colour.
    textView.tintColor = (dict["cursorColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) }
    placeholderLabel.text = dict["placeholder"] as? String ?? ""
    placeholderLabel.textColor =
      (dict["placeholderColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) } ?? .placeholderText
    textView.textContainerInset = UIEdgeInsets(
      top: Self.cgFloat(dict["paddingTop"]),
      left: Self.cgFloat(dict["paddingLeft"]),
      bottom: Self.cgFloat(dict["paddingBottom"]),
      right: Self.cgFloat(dict["paddingRight"])
    )
    minLines = (dict["minLines"] as? NSNumber)?.intValue ?? 1
    maxLines = (dict["maxLines"] as? NSNumber)?.intValue
    maxImageSide = (dict["maxImageSide"] as? NSNumber)?.intValue
    imageQuality = (dict["imageQuality"] as? NSNumber)?.doubleValue

    let isDark = (dict["isDark"] as? NSNumber)?.boolValue ?? false
    textView.overrideUserInterfaceStyle = isDark ? .dark : .light
    let appearance: UIKeyboardAppearance = isDark ? .dark : .light
    if textView.keyboardAppearance != appearance {
      textView.keyboardAppearance = appearance
      // A keyboard already up keeps its look until it is reloaded.
      if textView.isFirstResponder { textView.reloadInputViews() }
    }

    updatePlaceholder()
    measure()
  }

  /// A number Dart sent as a CGFloat, zero when missing.
  private static func cgFloat(_ value: Any?) -> CGFloat {
    (value as? NSNumber).map { CGFloat($0.doubleValue) } ?? 0
  }

  // MARK: Text

  /// Replaces the text and puts the selection at [base] and [extent]
  /// (UTF-16 offsets, as Dart's string indices are), or the caret at the
  /// end without them. Nothing of it is reported back as the user's.
  private func setText(_ text: String, base: Any?, extent: Any?) {
    settingText = true
    defer { settingText = false }
    reportedText = text
    if textView.text != text {
      textView.text = text
      // The undo stack holds ranges into the old text; undoing one into
      // the new text would land on the wrong characters.
      textView.undoManager?.removeAllActions()
    }
    select(base: base, extent: extent)
    updatePlaceholder()
    measure()
  }

  /// Puts the selection from [base] to [extent], held within the text, or
  /// the caret at the end when either is missing.
  private func select(base: Any?, extent: Any?) {
    let length = (textView.text as NSString? ?? "").length
    let start: Int
    let end: Int
    if let base = (base as? NSNumber)?.intValue, let extent = (extent as? NSNumber)?.intValue {
      start = min(max(0, min(base, extent)), length)
      end = min(max(0, max(base, extent)), length)
    } else {
      start = length
      end = length
    }
    let range = NSRange(location: start, length: end - start)
    if textView.selectedRange != range { textView.selectedRange = range }
  }

  /// The selection as Dart takes it: its start and end in UTF-16 offsets.
  private func selectionArguments() -> [String: Any] {
    let range = textView.selectedRange
    return ["selectionBase": range.location, "selectionExtent": range.location + range.length]
  }

  /// Reports the user's edit with the selection it leaves, and the height.
  func textViewDidChange(_ textView: UITextView) {
    updatePlaceholder()
    let text = textView.text ?? ""
    reportedText = text
    var arguments = selectionArguments()
    arguments["text"] = text
    channel.invokeMethod("textChanged", arguments: arguments)
    measure()
  }

  /// Reports the user moving the caret or the selection. One an edit makes
  /// before its `textViewDidChange` goes with that report instead.
  func textViewDidChangeSelection(_ textView: UITextView) {
    guard !settingText, (textView.text ?? "") == reportedText else { return }
    channel.invokeMethod("selectionChanged", arguments: selectionArguments())
  }

  /// Shows the placeholder only while there is no text, at the text's
  /// first line.
  private func updatePlaceholder() {
    placeholderLabel.isHidden = !textView.text.isEmpty
    layoutPlaceholder()
  }

  /// Puts the placeholder where the first line of text starts.
  private func layoutPlaceholder() {
    let inset = textView.textContainerInset
    let width = max(0, textView.bounds.width - inset.left - inset.right)
    placeholderLabel.frame = CGRect(
      x: inset.left,
      y: inset.top,
      width: width,
      height: placeholderLabel.font.lineHeight
    )
  }

  // MARK: Height

  /// Measures again when the width changes, as the text rewraps.
  private func layoutChanged() {
    let width = textView.bounds.width
    guard width != measuredWidth else { return }
    measuredWidth = width
    layoutPlaceholder()
    measure()
  }

  /// Reports the height of the text with its padding, and lets the text
  /// scroll only past [maxLines]. While it fits, scrolling stays off, so a
  /// new line does not scroll the text up for the frame before Flutter
  /// grows the view.
  private func measure() {
    let width = textView.bounds.width
    guard width > 0, let font = textView.font else { return }
    let height = textView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
    let lineHeight = font.lineHeight
    let inset = textView.textContainerInset
    let scrolls = maxLines.map { height > CGFloat($0) * lineHeight + inset.top + inset.bottom + 1 } ?? false
    contentHeight = height
    if textView.isScrollEnabled != scrolls {
      textView.isScrollEnabled = scrolls
      if scrolls {
        // Keep the caret in sight once the text first overflows.
        DispatchQueue.main.async { [weak self] in
          guard let self else { return }
          self.textView.scrollRangeToVisible(self.textView.selectedRange)
        }
      } else {
        textView.contentOffset = .zero
      }
    }
    layoutTextView()
    if let reported, reported.height == height, reported.lineHeight == lineHeight { return }
    reported = (height, lineHeight)
    channel.invokeMethod("heightChanged", arguments: ["height": height, "lineHeight": lineHeight])
  }

  // MARK: Focus

  /// Takes the keyboard now, or once the view is in a window.
  private func focus() {
    if textView.window != nil {
      textView.becomeFirstResponder()
    } else {
      wantsFocus = true
    }
  }

  /// Gives a focus asked for before the view had a window.
  private func giveWantedFocus() {
    guard wantsFocus, textView.window != nil else { return }
    wantsFocus = false
    // The view joins the window inside a layout pass; take the keyboard
    // after it.
    DispatchQueue.main.async { [weak self] in self?.textView.becomeFirstResponder() }
  }

  /// Reports that the field took the keyboard.
  func textViewDidBeginEditing(_ textView: UITextView) {
    channel.invokeMethod("focusChanged", arguments: ["focused": true])
  }

  /// Reports that the field gave up the keyboard.
  func textViewDidEndEditing(_ textView: UITextView) {
    channel.invokeMethod("focusChanged", arguments: ["focused": false])
  }

  // MARK: Images

  /// Encodes [images] off the main thread and sends them to Dart, or says
  /// why they could not be.
  private func encode(_ images: [UIImage], via: String) {
    let maxSide = maxImageSide
    let quality = imageQuality
    Self.encodeQueue.async { [weak self] in
      let encoded = images.map { Self.encode($0, maxSide: maxSide, quality: quality, via: via) }
      DispatchQueue.main.async {
        guard let self else { return }
        if images.isEmpty {
          self.channel.invokeMethod("failed", arguments: ["message": "The pasted images could not be read."])
        } else if encoded.contains(where: { $0 == nil }) {
          self.channel.invokeMethod("failed", arguments: ["message": "A pasted image could not be encoded."])
        } else {
          self.channel.invokeMethod("pasted", arguments: ["images": encoded.compactMap { $0 }])
        }
      }
    }
  }

  /// [image] scaled to at most [maxSide] pixels on its longer side and
  /// encoded as JPEG at [quality], or PNG without one; nil when it cannot
  /// be encoded.
  private static func encode(_ image: UIImage, maxSide: Int?, quality: Double?, via: String) -> [String: Any]? {
    let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    guard pixels.width > 0, pixels.height > 0 else { return nil }
    let longer = max(pixels.width, pixels.height)
    let factor = maxSide.map { min(1, CGFloat($0) / longer) } ?? 1
    var output = image
    // Redraw to scale down, to turn a rotated image upright (the encoders
    // write the pixels as stored and drop the orientation), or to flatten
    // transparency for JPEG.
    if factor < 1 || image.imageOrientation != .up || quality != nil {
      let size = CGSize(width: max(1, (pixels.width * factor).rounded()), height: max(1, (pixels.height * factor).rounded()))
      let format = UIGraphicsImageRendererFormat()
      format.scale = 1
      format.opaque = quality != nil
      output = UIGraphicsImageRenderer(size: size, format: format).image { context in
        if quality != nil {
          // JPEG has no transparency: put see-through parts on white,
          // not black.
          UIColor.white.setFill()
          context.fill(CGRect(origin: .zero, size: size))
        }
        image.draw(in: CGRect(origin: .zero, size: size))
      }
    }
    let data = quality.map { output.jpegData(compressionQuality: CGFloat($0)) } ?? output.pngData()
    guard let data else { return nil }
    return [
      "bytes": FlutterStandardTypedData(bytes: data),
      "mimeType": quality == nil ? "image/png" : "image/jpeg",
      "width": Int((output.size.width * output.scale).rounded()),
      "height": Int((output.size.height * output.scale).rounded()),
      "via": via,
    ]
  }
}

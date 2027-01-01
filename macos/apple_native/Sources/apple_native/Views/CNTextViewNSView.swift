import Cocoa
import FlutterMacOS
import ImageIO

/// An `NSTextView` that takes images pasted or dropped as well as text. An
/// image never lands in the text; it is handed to [onPasting] and
/// [onImages] instead. It also draws a placeholder while empty and lays its
/// text out inside an uneven padding.
final class CNPastingNSTextView: NSTextView {
  /// The pasteboard types read as images.
  static let imageTypes: [NSPasteboard.PasteboardType] = [.png, .tiff]

  /// Called with how many images a paste or drop brings, the moment it
  /// happens.
  var onPasting: ((Int) -> Void)?

  /// Called with the images a paste or drop brought and the path they came
  /// by.
  var onImages: (([NSImage], String) -> Void)?

  /// Called when the view takes (true) or gives up the keyboard.
  var onFocusChanged: ((Bool) -> Void)?

  /// Called when the view joins a window, so a focus asked for before it
  /// had one can be given.
  var onWindow: (() -> Void)?

  /// Space between the view's edges and its text.
  var padding = NSEdgeInsetsZero {
    didSet {
      // The inset holds the padding's totals, which is how the text view
      // sizes its container and itself; [textContainerOrigin] puts the
      // container at the uneven left and top.
      textContainerInset = NSSize(
        width: (padding.left + padding.right) / 2,
        height: (padding.top + padding.bottom) / 2
      )
      needsDisplay = true
    }
  }

  /// Drawn while the view is empty, as a plain text view has none.
  var placeholder: NSAttributedString? {
    didSet { needsDisplay = true }
  }

  /// Puts the text container at the padding's left and top.
  override var textContainerOrigin: NSPoint {
    NSPoint(x: padding.left, y: padding.top)
  }

  /// Whether [board] holds an image and no text: text wins, as many apps
  /// put a picture of what was copied beside its text (a cell, a styled
  /// paragraph), and the user meant the text.
  static func hasOnlyImages(_ board: NSPasteboard) -> Bool {
    board.availableType(from: imageTypes) != nil && board.availableType(from: [.string]) == nil
  }

  /// The images on [board], or nil when it holds none.
  static func images(on board: NSPasteboard) -> [NSImage]? {
    guard let images = board.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
      !images.isEmpty
    else { return nil }
    return images
  }

  /// Offers Paste while the pasteboard holds only images, as it does for
  /// text.
  override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
    if item.action == #selector(paste(_:)) && Self.hasOnlyImages(.general) {
      return isEditable
    }
    return super.validateUserInterfaceItem(item)
  }

  /// Takes the pasteboard's images on a paste the user asked for, else
  /// pastes as a text view does.
  override func paste(_ sender: Any?) {
    let board = NSPasteboard.general
    if Self.hasOnlyImages(board), let images = Self.images(on: board) {
      onPasting?(images.count)
      onImages?(images, "paste:")
      return
    }
    super.paste(sender)
  }

  /// Accepts image drops besides text, after the text types so that text
  /// wins when a drag carries both.
  override var readablePasteboardTypes: [NSPasteboard.PasteboardType] {
    super.readablePasteboardTypes + Self.imageTypes
  }

  /// Takes the images of a drop (or of any other read the text view makes
  /// in an image type), else reads as a text view does.
  override func readSelection(from pboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
    if Self.imageTypes.contains(type), let images = Self.images(on: pboard) {
      onPasting?(images.count)
      onImages?(images, pboard == NSPasteboard.general ? "paste:" : "drop")
      return true
    }
    return super.readSelection(from: pboard, type: type)
  }

  /// Draws the placeholder where the first line of text starts while the
  /// view is empty.
  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    guard string.isEmpty, let placeholder else { return }
    let origin = textContainerOrigin
    let padding = textContainer?.lineFragmentPadding ?? 0
    placeholder.draw(
      with: NSRect(
        x: origin.x + padding,
        y: origin.y,
        width: max(0, bounds.width - origin.x - self.padding.right - padding * 2),
        height: bounds.height - origin.y
      ),
      options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine]
    )
  }

  /// Reports taking the keyboard.
  override func becomeFirstResponder() -> Bool {
    let became = super.becomeFirstResponder()
    if became { onFocusChanged?(true) }
    return became
  }

  /// Reports giving up the keyboard.
  override func resignFirstResponder() -> Bool {
    let resigned = super.resignFirstResponder()
    if resigned { onFocusChanged?(false) }
    return resigned
  }

  /// Lets the owner give a focus asked for before there was a window.
  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    onWindow?()
  }
}

/// `CNTextView` on macOS: a plain `NSTextView` in an `NSScrollView` that
/// reports its text, its height, its focus and the images pasted or dropped
/// into it over its channel, on the same channel API as iOS.
final class CNTextViewNSView: NSView, NSTextViewDelegate {
  /// The channel to the Dart widget.
  private let channel: FlutterMethodChannel

  /// Scrolls the text once it outgrows the most lines.
  private let scrollView = NSScrollView()

  /// The text view shown.
  private let textView: CNPastingNSTextView

  /// The caret colour the text view started with, for a cursor colour
  /// that is taken away.
  private let defaultInsertionPointColor: NSColor

  /// Encodes pasted images off the main thread, one paste at a time, so
  /// the reports reach Dart in the order of the pastes.
  private static let encodeQueue = DispatchQueue(label: "apple_native.CNTextView.encode", qos: .userInitiated)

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
  /// with an edit, before `textDidChange`, goes with the edit's report
  /// instead, so Dart never gets a selection into text it doesn't have.
  private var reportedText = ""

  /// Whether Dart is setting the text and selection, which is not the
  /// user's doing and is not reported back.
  private var settingText = false

  /// The text view's own undo stack, rather than the window's it would
  /// share with everything else in the Flutter window, so replacing the
  /// text can clear it.
  private let ownUndoManager = UndoManager()

  /// Creates the view, its text and look from [args].
  init(viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "CupertinoNativeTextView_\(viewId)", binaryMessenger: messenger)
    textView = CNPastingNSTextView(frame: .zero)
    defaultInsertionPointColor = textView.insertionPointColor
    super.init(frame: .zero)

    let dict = args as? [String: Any] ?? [:]

    scrollView.drawsBackground = false
    scrollView.borderType = .noBorder
    scrollView.hasVerticalScroller = true
    scrollView.hasHorizontalScroller = false
    scrollView.autohidesScrollers = true
    scrollView.automaticallyAdjustsContentInsets = false
    scrollView.contentInsets = NSEdgeInsetsZero
    scrollView.verticalScrollElasticity = .none

    textView.isRichText = false
    textView.importsGraphics = false
    textView.allowsUndo = true
    textView.drawsBackground = false
    textView.isVerticallyResizable = true
    textView.isHorizontallyResizable = false
    textView.autoresizingMask = [.width]
    textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
    textView.textContainer?.widthTracksTextView = true
    textView.textContainer?.lineFragmentPadding = 0
    textView.delegate = self
    textView.string = dict["text"] as? String ?? ""
    reportedText = textView.string
    // Where Dart starts the caret, which it already knows.
    settingText = true
    select(base: dict["selectionBase"], extent: dict["selectionExtent"])
    settingText = false
    textView.onPasting = { [weak self] count in
      self?.channel.invokeMethod("pasting", arguments: ["count": count])
    }
    textView.onImages = { [weak self] images, via in self?.encode(images, via: via) }
    textView.onFocusChanged = { [weak self] focused in
      self?.channel.invokeMethod("focusChanged", arguments: ["focused": focused])
    }
    textView.onWindow = { [weak self] in self?.giveWantedFocus() }

    scrollView.documentView = textView
    addSubview(scrollView)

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
        self.unfocus()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Not made from a nib.
  required init?(coder: NSCoder) { nil }

  /// Lays out from the top, as Flutter does.
  override var isFlipped: Bool { true }

  /// Fills the view with the scroll view and measures again when the width
  /// changes, as the text rewraps.
  override func layout() {
    super.layout()
    scrollView.frame = bounds
    let visible = scrollView.contentSize
    // At least as tall as the view, so a click below short text still
    // lands in the text view and places the caret.
    textView.minSize = NSSize(width: 0, height: visible.height)
    if textView.frame.width != visible.width || textView.frame.height < visible.height {
      textView.setFrameSize(NSSize(width: visible.width, height: max(textView.frame.height, visible.height)))
    }
    let width = visible.width
    guard width != measuredWidth else { return }
    measuredWidth = width
    measure()
  }

  // MARK: Config

  /// Applies the look and behaviour Dart sent, at creation or later.
  private func apply(_ dict: [String: Any]) {
    let fontSize = (dict["fontSize"] as? NSNumber).map { CGFloat($0.doubleValue) } ?? 13
    let font = NSFont.systemFont(ofSize: fontSize)
    let textColor = (dict["textColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) } ?? .textColor
    textView.font = font
    textView.textColor = textColor
    textView.typingAttributes = [.font: font, .foregroundColor: textColor]
    textView.insertionPointColor =
      (dict["cursorColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) } ?? defaultInsertionPointColor
    let placeholderColor =
      (dict["placeholderColor"] as? NSNumber).map { ImageUtils.colorFromARGB($0.intValue) } ?? .placeholderTextColor
    let placeholder = dict["placeholder"] as? String ?? ""
    textView.placeholder = placeholder.isEmpty
      ? nil
      : NSAttributedString(string: placeholder, attributes: [.font: font, .foregroundColor: placeholderColor])
    textView.padding = NSEdgeInsets(
      top: Self.cgFloat(dict["paddingTop"]),
      left: Self.cgFloat(dict["paddingLeft"]),
      bottom: Self.cgFloat(dict["paddingBottom"]),
      right: Self.cgFloat(dict["paddingRight"])
    )
    maxLines = (dict["maxLines"] as? NSNumber)?.intValue
    maxImageSide = (dict["maxImageSide"] as? NSNumber)?.intValue
    imageQuality = (dict["imageQuality"] as? NSNumber)?.doubleValue
    let isDark = (dict["isDark"] as? NSNumber)?.boolValue ?? false
    appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
    measure()
  }

  /// A number Dart sent as a CGFloat, zero when missing.
  private static func cgFloat(_ value: Any?) -> CGFloat {
    (value as? NSNumber).map { CGFloat($0.doubleValue) } ?? 0
  }

  // MARK: Text

  /// Gives the text view its own undo stack.
  func undoManager(for view: NSTextView) -> UndoManager? { ownUndoManager }

  /// Replaces the text and puts the selection at [base] and [extent]
  /// (UTF-16 offsets, as Dart's string indices are), or the caret at the
  /// end without them. Nothing of it is reported back as the user's.
  private func setText(_ text: String, base: Any?, extent: Any?) {
    settingText = true
    defer { settingText = false }
    reportedText = text
    if textView.string != text {
      textView.string = text
      // The undo stack holds ranges into the old text; undoing one into
      // the new text would land on the wrong characters.
      ownUndoManager.removeAllActions()
    }
    select(base: base, extent: extent)
    textView.needsDisplay = true
    measure()
  }

  /// Puts the selection from [base] to [extent], held within the text, or
  /// the caret at the end when either is missing.
  private func select(base: Any?, extent: Any?) {
    let length = (textView.string as NSString).length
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
    if textView.selectedRange() != range { textView.setSelectedRange(range) }
  }

  /// The selection as Dart takes it: its start and end in UTF-16 offsets.
  private func selectionArguments() -> [String: Any] {
    let range = textView.selectedRange()
    return ["selectionBase": range.location, "selectionExtent": range.location + range.length]
  }

  /// Reports the user's edit with the selection it leaves, and the height.
  func textDidChange(_ notification: Notification) {
    // The placeholder shows only while empty, so it is redrawn as the text
    // comes and goes.
    textView.needsDisplay = true
    reportedText = textView.string
    var arguments = selectionArguments()
    arguments["text"] = textView.string
    channel.invokeMethod("textChanged", arguments: arguments)
    measure()
  }

  /// Reports the user moving the caret or the selection. One an edit makes
  /// before its `textDidChange` goes with that report instead.
  func textViewDidChangeSelection(_ notification: Notification) {
    guard !settingText, textView.string == reportedText else { return }
    channel.invokeMethod("selectionChanged", arguments: selectionArguments())
  }

  // MARK: Height

  /// Reports the height of the text with its padding, and lets the text
  /// scroll (and bounce) only past [maxLines].
  private func measure() {
    guard measuredWidth > 0,
      let layoutManager = textView.layoutManager,
      let container = textView.textContainer,
      let font = textView.font
    else { return }
    layoutManager.ensureLayout(for: container)
    let padding = textView.padding
    let height = ceil(layoutManager.usedRect(for: container).height) + padding.top + padding.bottom
    let lineHeight = layoutManager.defaultLineHeight(for: font)
    let scrolls = maxLines.map { height > CGFloat($0) * lineHeight + padding.top + padding.bottom + 1 } ?? false
    scrollView.verticalScrollElasticity = scrolls ? .automatic : .none
    if !scrolls {
      // Text that fits sits at the top, even if it scrolled while Flutter
      // had yet to grow the view.
      scrollView.contentView.scroll(to: .zero)
      scrollView.reflectScrolledClipView(scrollView.contentView)
    }
    if let reported, reported.height == height, reported.lineHeight == lineHeight { return }
    reported = (height, lineHeight)
    channel.invokeMethod("heightChanged", arguments: ["height": height, "lineHeight": lineHeight])
  }

  // MARK: Focus

  /// Takes the keyboard now, or once the view is in a window.
  private func focus() {
    if let window = textView.window {
      window.makeFirstResponder(textView)
    } else {
      wantsFocus = true
    }
  }

  /// Gives a focus asked for before the view had a window.
  private func giveWantedFocus() {
    guard wantsFocus, textView.window != nil else { return }
    wantsFocus = false
    DispatchQueue.main.async { [weak self] in
      guard let self, let window = self.textView.window else { return }
      window.makeFirstResponder(self.textView)
    }
  }

  /// Hands the keyboard back to the Flutter view, so Flutter's own focus
  /// and shortcuts work again.
  private func unfocus() {
    wantsFocus = false
    guard let window = textView.window, window.firstResponder === textView else { return }
    window.makeFirstResponder(flutterView ?? window.contentView)
  }

  /// The Flutter view that hosts this platform view.
  private var flutterView: NSView? {
    var view = superview
    while let current = view {
      if NSStringFromClass(type(of: current)) == "FlutterView" { return current }
      view = current.superview
    }
    return window?.contentViewController?.view
  }

  // MARK: Images

  /// Encodes [images] off the main thread and sends them to Dart, or says
  /// why they could not be.
  private func encode(_ images: [NSImage], via: String) {
    // NSImage picks its best representation on the main thread; the pixels
    // are then plain CGImages, safe to scale and encode elsewhere.
    let cgImages = images.map { $0.cgImage(forProposedRect: nil, context: nil, hints: nil) }
    let maxSide = maxImageSide
    let quality = imageQuality
    Self.encodeQueue.async { [weak self] in
      let encoded = cgImages.map { image in
        image.flatMap { Self.encode($0, maxSide: maxSide, quality: quality, via: via) }
      }
      DispatchQueue.main.async {
        guard let self else { return }
        if encoded.isEmpty || encoded.contains(where: { $0 == nil }) {
          self.channel.invokeMethod("failed", arguments: ["message": "A pasted image could not be read or encoded."])
        } else {
          self.channel.invokeMethod("pasted", arguments: ["images": encoded.compactMap { $0 }])
        }
      }
    }
  }

  /// [image] scaled to at most [maxSide] pixels on its longer side and
  /// encoded as JPEG at [quality], or PNG without one; nil when it cannot
  /// be encoded.
  private static func encode(_ image: CGImage, maxSide: Int?, quality: Double?, via: String) -> [String: Any]? {
    let width = CGFloat(image.width)
    let height = CGFloat(image.height)
    guard width > 0, height > 0 else { return nil }
    let factor = maxSide.map { min(1, CGFloat($0) / max(width, height)) } ?? 1
    var output = image
    // Redraw to scale down, or to flatten transparency for JPEG.
    if factor < 1 || quality != nil {
      let size = CGSize(width: max(1, (width * factor).rounded()), height: max(1, (height * factor).rounded()))
      guard
        let context = CGContext(
          data: nil,
          width: Int(size.width),
          height: Int(size.height),
          bitsPerComponent: 8,
          bytesPerRow: 0,
          space: CGColorSpace(name: CGColorSpace.sRGB)!,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else { return nil }
      context.interpolationQuality = .high
      if quality != nil {
        // JPEG has no transparency: put see-through parts on white, not
        // black.
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
      }
      context.draw(image, in: CGRect(origin: .zero, size: size))
      guard let scaled = context.makeImage() else { return nil }
      output = scaled
    }
    let data = NSMutableData()
    let type = quality == nil ? "public.png" : "public.jpeg"
    guard let destination = CGImageDestinationCreateWithData(data, type as CFString, 1, nil) else { return nil }
    let properties: [CFString: Any] = quality.map { [kCGImageDestinationLossyCompressionQuality: $0] } ?? [:]
    CGImageDestinationAddImage(destination, output, properties as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return [
      "bytes": FlutterStandardTypedData(bytes: data as Data),
      "mimeType": quality == nil ? "image/png" : "image/jpeg",
      "width": output.width,
      "height": output.height,
      "via": via,
    ]
  }
}

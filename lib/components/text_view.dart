import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../channel/params.dart';
import '../utils/platform_guard.dart';
import '../utils/theme_helper.dart';

/// The view type both platforms register the native field under.
const String _viewType = 'CupertinoNativeTextView';

/// How tall one line is, as a multiple of the font size, until the native
/// field reports the real height: close to the system font's line height on
/// both platforms (20.3pt for 17pt on iOS), so the first frame is near
/// enough that the report does not visibly resize it.
const double _estimatedLineHeightFactor = 1.2;

/// An image pasted into a [CNTextView], encoded.
@immutable
class CNTextViewImage {
  /// Creates an image of [bytes] encoded as [mimeType].
  const CNTextViewImage({
    required this.bytes,
    required this.mimeType,
    required this.width,
    required this.height,
    required this.via,
  });

  /// The encoded image.
  final Uint8List bytes;

  /// `image/png`, or `image/jpeg` when [CNTextView.imageQuality] is set.
  final String mimeType;

  /// The width in pixels, after any downscale.
  final int width;

  /// The height in pixels, after any downscale.
  final int height;

  /// The path the image came by, for diagnostics only: `paste:` (the edit
  /// menu or the keyboard's paste suggestion on iOS, Edit > Paste or Cmd-V
  /// on macOS), `itemProviders` (a paste or drop handed over as item
  /// providers on iOS), or `drop` (a drag dropped on the field on macOS).
  final String via;
}

/// Controls a [CNTextView]: its text, its selection and its focus.
///
/// One controller drives one field at a time.
class CNTextViewController {
  /// Creates a controller. The field starts with [CNTextView.text] unless
  /// [setText] is called before it is built.
  CNTextViewController();

  /// The field this controller drives, while it is built.
  _CNTextViewState? _state;

  /// The text set before the field was built, which it then starts with.
  String? _pendingText;

  /// The selection set with [_pendingText], which the field then starts
  /// with.
  TextSelection? _pendingSelection;

  /// The text the field holds.
  String get text => _state?._text ?? _pendingText ?? '';

  /// The field's selection, or its caret when collapsed, as UTF-16 offsets
  /// into [text] (the same as Dart's `String` indices): as the user or
  /// [setText] last left it.
  TextSelection get selection =>
      _state?._selection ??
      _pendingSelection ??
      TextSelection.collapsed(offset: text.length);

  /// Whether the field has the keyboard.
  bool get isFocused => _state?._focused ?? false;

  /// Replaces the field's text and puts the caret at [selection], or at
  /// the text's end without one; a selection past the text is held to its
  /// end. Neither [CNTextView.onChanged] nor [CNTextView.onSelectionChanged]
  /// is called: they report the user's edits only, so a caller that sets
  /// the text from its own state does not hear the change back.
  Future<void> setText(String text, {TextSelection? selection}) async {
    final state = _state;
    final held = _held(selection, text);
    if (state == null) {
      _pendingText = text;
      _pendingSelection = held;
      return;
    }
    await state._setText(text, held, sendSelection: selection != null);
  }

  /// [selection] held within [text], or the caret at its end without one.
  static TextSelection _held(TextSelection? selection, String text) {
    if (selection == null || !selection.isValid) {
      return TextSelection.collapsed(offset: text.length);
    }
    return selection.copyWith(
      baseOffset: selection.baseOffset.clamp(0, text.length),
      extentOffset: selection.extentOffset.clamp(0, text.length),
    );
  }

  /// Gives the field the keyboard. Before the native field exists, it takes
  /// the keyboard as soon as it does.
  Future<void> focus() async => _state?._focus();

  /// Takes the keyboard away from the field.
  Future<void> unfocus() async => _state?._unfocus();
}

/// A native multi-line text field: `UITextView` on iOS, `NSTextView` in an
/// `NSScrollView` on macOS.
///
/// It grows with its text from [minLines] to [maxLines] and scrolls past
/// that. Typing, text paste, selection, the edit menu, undo, dictation and
/// autocorrect are all the system's own. It reports the text
/// ([onChanged]) and the selection ([onSelectionChanged]) as the user
/// changes them; [CNTextViewController.setText] sets both together.
///
/// It also takes images pasted, which a Flutter text field cannot: from
/// the edit menu's Paste and, on iOS, the keyboard's "Paste screenshot"
/// suggestion, with no "Allow Paste?" prompt since the user asked for the
/// paste. An image never lands in the text; [onImagesPasting] reports it at
/// once, then [onImagesPasted] hands over the encoded bytes (or
/// [onImagePasteFailed] says why not), so a caller can show a placeholder
/// from the tap while the image is encoded off the main thread.
///
/// The field takes every touch inside it (taps place the caret, drags
/// select and scroll), so it needs a bounded width. Throws
/// [UnsupportedError] on any platform but iOS and macOS.
class CNTextView extends StatefulWidget {
  /// Creates the field, showing [text] at first.
  const CNTextView({
    super.key,
    this.text = '',
    this.controller,
    this.onChanged,
    this.onSelectionChanged,
    this.onFocusChanged,
    this.autofocus = false,
    this.minLines = 1,
    this.maxLines = 6,
    this.fontSize = 17,
    this.textColor,
    this.cursorColor,
    this.placeholder,
    this.placeholderColor,
    this.padding = EdgeInsets.zero,
    this.brightness,
    this.onImagesPasting,
    this.onImagesPasted,
    this.onImagePasteFailed,
    this.maxImageSide,
    this.imageQuality,
  }) : assert(minLines > 0),
       assert(maxLines == null || maxLines >= minLines),
       assert(maxImageSide == null || maxImageSide > 0),
       assert(imageQuality == null || (imageQuality >= 0 && imageQuality <= 1));

  /// The text shown at first. Later changes go through [controller].
  final String text;

  /// Sets the text and moves the keyboard to and from the field.
  final CNTextViewController? controller;

  /// Called with the text after each edit the user makes.
  final ValueChanged<String>? onChanged;

  /// Called with the selection, or the caret when collapsed, each time the
  /// user moves it or an edit does: UTF-16 offsets into the text, the same
  /// as Dart's `String` indices. After an edit it comes after
  /// [onChanged], so the text it indexes is the one just reported.
  final ValueChanged<TextSelection>? onSelectionChanged;

  /// Called when the field takes the keyboard (true) or gives it up.
  final ValueChanged<bool>? onFocusChanged;

  /// Whether the field takes the keyboard as soon as it shows.
  final bool autofocus;

  /// The fewest lines the field is tall.
  final int minLines;

  /// The most lines the field grows to before it scrolls; null to grow
  /// without bound.
  final int? maxLines;

  /// The size of the text, in points, in the system font, before the
  /// user's text size: drawn scaled by `MediaQuery.textScalerOf`, as
  /// Flutter's own text is, so the field matches the text around it.
  final double fontSize;

  /// The colour of the text; null keeps the system's label colour.
  final Color? textColor;

  /// The colour of the caret (and on iOS the selection); null keeps the
  /// system's.
  final Color? cursorColor;

  /// Shown while the field is empty.
  final String? placeholder;

  /// The colour of [placeholder]; null keeps the system's placeholder
  /// colour.
  final Color? placeholderColor;

  /// Space between the field's edges and its text, inside the field: it
  /// scrolls with the text and takes touches. Zero by default, so a caller
  /// can lay out the field exactly.
  final EdgeInsets padding;

  /// Whether the field (and on iOS its keyboard) is light or dark; null
  /// follows [MediaQuery.platformBrightnessOf].
  final Brightness? brightness;

  /// Called with how many images a paste brought, the moment the user
  /// pastes them and before they are encoded.
  final ValueChanged<int>? onImagesPasting;

  /// Called with the images a paste brought, once encoded. Calls come in
  /// the order of the pastes, each after its [onImagesPasting].
  final ValueChanged<List<CNTextViewImage>>? onImagesPasted;

  /// Called in place of [onImagesPasted] when a paste's images could not
  /// be read or encoded, with why.
  final ValueChanged<String>? onImagePasteFailed;

  /// When set, an image whose longer side is more pixels than this is
  /// scaled down to it.
  final int? maxImageSide;

  /// When set, images are encoded as JPEG at this quality, from 0 to 1;
  /// when null, as PNG.
  final double? imageQuality;

  /// Creates the field's state.
  @override
  State<CNTextView> createState() => _CNTextViewState();
}

/// Holds the channel to the native field, the text it holds and the
/// height it last reported.
class _CNTextViewState extends State<CNTextView> {
  /// The native field's channel, once it is made.
  MethodChannel? _channel;

  /// The text the native field holds, as last set or reported.
  late String _text;

  /// The native field's selection, as last set or reported.
  late TextSelection _selection;

  /// Whether the native field has the keyboard.
  bool _focused = false;

  /// Whether to give the field the keyboard once it exists: for
  /// [CNTextView.autofocus], or a [CNTextViewController.focus] that came
  /// before the field did.
  bool _focusOnCreate = false;

  /// The height of the field's text with its padding, as the native field
  /// last reported it; null until the first report.
  double? _contentHeight;

  /// The height of one line, as the native field last reported it; null
  /// until the first report.
  double? _lineHeight;

  /// The look last sent to the native field, so a rebuild that changes
  /// nothing sends nothing.
  Map<String, Object?>? _sentConfig;

  /// The controller in use, as [CNTextView.controller] may change.
  CNTextViewController? _controller;

  /// Takes the controller's pending text, or the widget's.
  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    _text = _controller?._pendingText ?? widget.text;
    _selection =
        _controller?._pendingSelection ??
        TextSelection.collapsed(offset: _text.length);
    _controller?._pendingText = null;
    _controller?._pendingSelection = null;
    _controller?._state = this;
    _focusOnCreate = widget.autofocus;
  }

  /// Moves to a new controller and sends a changed look.
  @override
  void didUpdateWidget(covariant CNTextView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != _controller) {
      if (_controller?._state == this) _controller!._state = null;
      _controller = widget.controller;
      _controller?._state = this;
    }
    _sendConfigIfChanged();
  }

  /// Sends a changed brightness, as the platform's may change while the
  /// field shows.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sendConfigIfChanged();
  }

  /// Stops listening and lets go of the controller.
  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    if (_controller?._state == this) _controller!._state = null;
    super.dispose();
  }

  /// Whether the field is drawn dark: as [CNTextView.brightness] says, or
  /// as the rest of the package's native views are.
  bool get _isDark => switch (widget.brightness) {
    null => ThemeHelper.isDark(context),
    final brightness => brightness == Brightness.dark,
  };

  /// The field's look and behaviour, as the native field takes it both at
  /// creation and in `setConfig`.
  Map<String, Object?> _config() => <String, Object?>{
    'fontSize': _fontSize,
    'minLines': widget.minLines,
    'maxLines': widget.maxLines,
    'textColor': resolveColorToArgb(widget.textColor, context),
    'cursorColor': resolveColorToArgb(widget.cursorColor, context),
    'placeholder': widget.placeholder ?? '',
    'placeholderColor': resolveColorToArgb(widget.placeholderColor, context),
    'paddingLeft': widget.padding.left,
    'paddingTop': widget.padding.top,
    'paddingRight': widget.padding.right,
    'paddingBottom': widget.padding.bottom,
    'isDark': _isDark,
    'maxImageSide': widget.maxImageSide,
    'imageQuality': widget.imageQuality,
  };

  /// Sends the look when it differs from what the native field has.
  void _sendConfigIfChanged() {
    final channel = _channel;
    if (channel == null) return;
    final config = _config();
    if (mapEquals(config, _sentConfig)) return;
    _sentConfig = config;
    channel.invokeMethod<void>('setConfig', config);
  }

  /// The height of one line: the native field's, or an estimate from the
  /// font size before its first report.
  double get _effectiveLineHeight =>
      _lineHeight ?? _fontSize * _estimatedLineHeightFactor;

  /// [CNTextView.fontSize] at the user's text size, as Flutter's text
  /// draws it; the native font alone wouldn't follow it.
  double get _fontSize =>
      MediaQuery.textScalerOf(context).scale(widget.fontSize);

  /// The field's height: its text's, held between [CNTextView.minLines]
  /// and [CNTextView.maxLines] lines plus the padding.
  double get _height {
    final line = _effectiveLineHeight;
    final vertical = widget.padding.vertical;
    final min = widget.minLines * line + vertical;
    final maxLines = widget.maxLines;
    final max = maxLines == null ? double.infinity : maxLines * line + vertical;
    return (_contentHeight ?? min).clamp(min, math.max(min, max));
  }

  /// Builds the native field at its height.
  @override
  Widget build(BuildContext context) {
    requireApplePlatform('CNTextView');
    final creationParams = <String, Object?>{
      ..._config(),
      'text': _text,
      'selectionBase': _selection.baseOffset,
      'selectionExtent': _selection.extentOffset,
    };
    // The field takes every touch: taps place the caret, drags select and
    // scroll, and a long press brings up the edit menu.
    final gestureRecognizers = <Factory<OneSequenceGestureRecognizer>>{
      Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
    };
    final Widget view = defaultTargetPlatform == TargetPlatform.iOS
        ? UiKitView(
            viewType: _viewType,
            creationParamsCodec: const StandardMessageCodec(),
            creationParams: creationParams,
            onPlatformViewCreated: _created,
            gestureRecognizers: gestureRecognizers,
          )
        : AppKitView(
            viewType: _viewType,
            creationParamsCodec: const StandardMessageCodec(),
            creationParams: creationParams,
            onPlatformViewCreated: _created,
            gestureRecognizers: gestureRecognizers,
          );
    return SizedBox(height: _height, child: view);
  }

  /// Listens to the field made as [id].
  void _created(int id) {
    final channel = MethodChannel('${_viewType}_$id');
    _channel = channel;
    _sentConfig = _config();
    channel.setMethodCallHandler(_heard);
    // The native field holds the request until it is in a window, as it
    // can take the keyboard only then.
    if (_focusOnCreate) {
      _focusOnCreate = false;
      channel.invokeMethod<void>('focus');
    }
  }

  /// Hands on what the field says.
  Future<void> _heard(MethodCall call) async {
    final arguments = (call.arguments as Map<Object?, Object?>?) ?? const {};
    switch (call.method) {
      case 'textChanged':
        final text = arguments['text']! as String;
        _text = text;
        final selection = _selectionIn(arguments);
        final moved = selection != null && selection != _selection;
        if (selection != null) _selection = selection;
        widget.onChanged?.call(text);
        if (moved) widget.onSelectionChanged?.call(selection);
      case 'selectionChanged':
        final selection = _selectionIn(arguments);
        if (selection == null || selection == _selection) return;
        _selection = selection;
        widget.onSelectionChanged?.call(selection);
      case 'heightChanged':
        final height = (arguments['height']! as num).toDouble();
        final lineHeight = (arguments['lineHeight'] as num?)?.toDouble();
        if (height == _contentHeight && lineHeight == _lineHeight) return;
        setState(() {
          _contentHeight = height;
          _lineHeight = lineHeight ?? _lineHeight;
        });
      case 'focusChanged':
        final focused = arguments['focused']! as bool;
        if (focused == _focused) return;
        _focused = focused;
        widget.onFocusChanged?.call(focused);
      case 'pasting':
        widget.onImagesPasting?.call(arguments['count']! as int);
      case 'pasted':
        widget.onImagesPasted?.call([
          for (final image in arguments['images']! as List<Object?>)
            _image(image! as Map<Object?, Object?>),
        ]);
      case 'failed':
        widget.onImagePasteFailed?.call(arguments['message']! as String);
    }
  }

  /// The selection a report carries, held within the text; null when it
  /// carries none.
  TextSelection? _selectionIn(Map<Object?, Object?> arguments) {
    final base = arguments['selectionBase'] as int?;
    final extent = arguments['selectionExtent'] as int?;
    if (base == null || extent == null) return null;
    return TextSelection(
      baseOffset: base.clamp(0, _text.length),
      extentOffset: extent.clamp(0, _text.length),
    );
  }

  /// Reads one image of a `pasted` report.
  CNTextViewImage _image(Map<Object?, Object?> image) => CNTextViewImage(
    bytes: image['bytes']! as Uint8List,
    mimeType: image['mimeType']! as String,
    width: image['width']! as int,
    height: image['height']! as int,
    via: image['via']! as String,
  );

  /// Sets the native field's text and [selection] without it reporting
  /// the change back. The selection goes to the native field only when
  /// [sendSelection]; else it puts the caret at the end itself.
  Future<void> _setText(
    String text,
    TextSelection selection, {
    required bool sendSelection,
  }) async {
    _text = text;
    _selection = selection;
    await _channel?.invokeMethod<void>('setText', {
      'text': text,
      if (sendSelection) 'selectionBase': selection.baseOffset,
      if (sendSelection) 'selectionExtent': selection.extentOffset,
    });
  }

  /// Gives the field the keyboard, now or once it exists.
  Future<void> _focus() async {
    final channel = _channel;
    if (channel == null) {
      _focusOnCreate = true;
      return;
    }
    await channel.invokeMethod<void>('focus');
  }

  /// Takes the keyboard away from the field.
  Future<void> _unfocus() async {
    _focusOnCreate = false;
    await _channel?.invokeMethod<void>('unfocus');
  }
}

import 'dart:ui' show ColorSpace;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../utils/platform_guard.dart';
import '../utils/theme_helper.dart';
import '../utils/modal_hide_mixin.dart';

/// The system colour well: a round swatch of the selected colour that opens
/// the system colour picker when tapped.
///
/// On iOS this embeds a `UIColorWell`, which presents
/// `UIColorPickerViewController` (grid, spectrum and sliders, the
/// eyedropper, saved colours) by itself. On macOS it embeds an
/// `NSColorWell` in its minimal style, which opens the system colour
/// popover. Throws [UnsupportedError] on any platform but iOS and macOS.
///
/// ```dart
/// CNColorWell(
///   color: accent,
///   title: 'Accent Color',
///   semanticLabel: 'Accent color',
///   onChanged: (c) => setState(() => accent = c),
/// )
/// ```
///
/// On iOS the well also takes a colour dragged onto it, which is reported
/// through [onChanged] like a picked one. The picker opens in the app's
/// brightness (`MediaQuery.platformBrightness`), not the system appearance.
///
/// ## Colour space
///
/// Colours cross the platform channel as 8-bit sRGB (`0xAARRGGBB`). The
/// picker can produce colours outside sRGB (its Display P3 sliders, or the
/// eyedropper on a P3 photo); those are converted to sRGB and clipped to its
/// gamut, so [onChanged] always receives an sRGB [Color]. A [color] in
/// another colour space (e.g. `ColorSpace.displayP3`) is converted to sRGB
/// before it is shown.
class CNColorWell extends StatefulWidget {
  /// Creates a native colour well.
  const CNColorWell({
    super.key,
    required this.color,
    required this.onChanged,
    this.supportsAlpha = true,
    this.title,
    this.supportsEyedropper = true,
    this.enabled = true,
    this.size = 32.0,
    this.autoHideOnModal = true,
    this.semanticLabel,
  });

  /// The selected colour shown in the well.
  final Color color;

  /// Called with each colour the user picks. The native picker reports
  /// colours continuously while the user drags in it.
  final ValueChanged<Color> onChanged;

  /// Whether the user can pick a transparent colour. When false, the picker
  /// hides its opacity slider and every colour is opaque. Defaults to true,
  /// as `UIColorWell`.
  final bool supportsAlpha;

  /// Title of the colour picker, e.g. `'Stroke Color'`. iOS shows it at the
  /// top of the picker; `NSColorWell` has no picker title, so it is ignored
  /// on macOS.
  final String? title;

  /// Whether the picker offers the eyedropper. Applies on iOS only
  /// (`UIColorWell.supportsEyedropper`); macOS always offers it.
  final bool supportsEyedropper;

  /// Whether the control is interactive.
  final bool enabled;

  /// Width and height of the well on iOS.
  ///
  /// The macOS well keeps the shape of `NSColorWell` (44 × 24 points at the
  /// default 32) and scales with this size, e.g. 60.5 × 33 at 44.
  final double size;

  /// When true (default), destroys the native colour well's PlatformView
  /// while a modal sheet is presented above this widget's host route.
  /// Prevents the iOS hybrid-composition z-order bleed (Issue #53) where the
  /// host-page PlatformView's pixels leak through a sheet that also contains
  /// a PlatformView (CN-widget). Requires `CNTabBarRouteObserver()` to be
  /// registered in the app's `navigatorObservers`. No effect on macOS.
  ///
  /// The colour picker the well opens is a UIKit presentation, not a Flutter
  /// route, so it does not hide the well.
  final bool autoHideOnModal;

  /// What VoiceOver reads for the well, e.g. `'Accent color'`.
  ///
  /// A native control cannot borrow the text next to it the way a Flutter
  /// widget in `MergeSemantics` can, so without this VoiceOver announces
  /// only "Color well". Pass the same text as its visible label.
  final String? semanticLabel;

  @override
  State<CNColorWell> createState() => _CNColorWellState();
}

/// Converts [color] to 8-bit sRGB ARGB (`0xAARRGGBB`), first converting it
/// from its colour space and clipping components outside sRGB.
int _srgbArgb(Color color) {
  final c = color.colorSpace == ColorSpace.sRGB
      ? color
      : color.withValues(colorSpace: ColorSpace.sRGB);
  int channel(double v) => (v.clamp(0.0, 1.0) * 255.0).round();
  return (channel(c.a) << 24) |
      (channel(c.r) << 16) |
      (channel(c.g) << 8) |
      channel(c.b);
}

/// Size of the box an `NSColorWell` in the minimal style fills on macOS at
/// the default [CNColorWell.size] of 32. Other sizes scale it.
const Size _kMacOSColorWellSize = Size(44, 24);

/// The macOS well for a [CNColorWell.size] of [size]: the system shape,
/// scaled so the default 32 gives the system size.
Size _macOSColorWellSize(double size) => _kMacOSColorWellSize * (size / 32);

class _CNColorWellState extends State<CNColorWell>
    with ModalHideMixin<CNColorWell> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;

  int? _lastColor;
  bool? _lastSupportsAlpha;
  bool? _lastSupportsEyedropper;
  String? _lastTitle;
  bool? _lastEnabled;
  String? _lastSemanticLabel;
  bool? _lastIsDark;
  bool get _isDark => ThemeHelper.isDark(context);

  /// The colour as sent to the native well.
  int get _colorArgb => _srgbArgb(widget.color);

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CNColorWell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPropsToNativeIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    requireApplePlatform('CNColorWell');

    const viewType = 'CupertinoNativeColorWell';
    // A fixed size, so the well also works in a Row, where a platform view
    // would otherwise try to grow to an infinite width.
    final size = defaultTargetPlatform == TargetPlatform.macOS
        ? _macOSColorWellSize(widget.size)
        : Size.square(widget.size);

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native UIColorWell to remove its PlatformView from the shared iOS
    // PlatformView container.
    final hidden = maybeHiddenPlaceholder(
      height: size.height,
      width: size.width,
    );
    if (hidden != null) return hidden;

    final creationParams = <String, dynamic>{
      'color': _colorArgb,
      'supportsAlpha': widget.supportsAlpha,
      'supportsEyedropper': widget.supportsEyedropper,
      if (widget.title != null) 'title': widget.title,
      'enabled': widget.enabled,
      if (widget.semanticLabel != null) 'semanticLabel': widget.semanticLabel,
      'isDark': _isDark,
    };

    final gestureRecognizers = <Factory<OneSequenceGestureRecognizer>>{
      Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
    };

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return wrapWithModalInteractionGuard(
        ClipRect(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: UiKitView(
              viewType: viewType,
              creationParamsCodec: const StandardMessageCodec(),
              creationParams: creationParams,
              onPlatformViewCreated: _onPlatformViewCreated,
              gestureRecognizers: gestureRecognizers,
            ),
          ),
        ),
      );
    }

    // macOS
    return ClipRect(
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: AppKitView(
          viewType: viewType,
          creationParamsCodec: const StandardMessageCodec(),
          creationParams: creationParams,
          onPlatformViewCreated: _onPlatformViewCreated,
          gestureRecognizers: gestureRecognizers,
        ),
      ),
    );
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('CupertinoNativeColorWell_$id');
    _channel = channel;
    channel.setMethodCallHandler(_onMethodCall);
    _cacheCurrentProps();
    _syncBrightnessIfNeeded();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'colorChanged') {
      final args = call.arguments as Map?;
      final argb = (args?['color'] as num?)?.toInt();
      if (argb != null) {
        // Remember it first, so the rebuild the parent does in onChanged
        // does not send the colour back to the picker the user is in.
        _lastColor = argb;
        widget.onChanged(Color(argb));
      }
    }
    return null;
  }

  void _cacheCurrentProps() {
    _lastColor = _colorArgb;
    _lastSupportsAlpha = widget.supportsAlpha;
    _lastSupportsEyedropper = widget.supportsEyedropper;
    _lastTitle = widget.title;
    _lastEnabled = widget.enabled;
    _lastSemanticLabel = widget.semanticLabel;
    _lastIsDark = _isDark;
  }

  /// Sends [method] to the native view, ignoring the error a view that has
  /// just been destroyed (e.g. hidden under a sheet) answers with. A view
  /// created again gets the current values from its creation params.
  Future<void> _invoke(
    MethodChannel channel,
    String method,
    Map<String, dynamic> args,
  ) async {
    try {
      await channel.invokeMethod(method, args);
    } catch (_) {}
  }

  Future<void> _syncPropsToNativeIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;

    final color = _colorArgb;

    if (_lastColor != color) {
      _lastColor = color;
      await _invoke(channel, 'setColor', {'color': color});
    }

    if (_lastSupportsAlpha != widget.supportsAlpha ||
        _lastSupportsEyedropper != widget.supportsEyedropper ||
        _lastTitle != widget.title) {
      _lastSupportsAlpha = widget.supportsAlpha;
      _lastSupportsEyedropper = widget.supportsEyedropper;
      _lastTitle = widget.title;
      await _invoke(channel, 'setOptions', {
        'supportsAlpha': widget.supportsAlpha,
        'supportsEyedropper': widget.supportsEyedropper,
        'title': widget.title,
      });
    }

    if (_lastEnabled != widget.enabled) {
      _lastEnabled = widget.enabled;
      await _invoke(channel, 'setEnabled', {'enabled': widget.enabled});
    }

    if (_lastSemanticLabel != widget.semanticLabel) {
      _lastSemanticLabel = widget.semanticLabel;
      await _invoke(channel, 'setSemanticLabel', {
        'label': widget.semanticLabel,
      });
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;
    final isDark = _isDark;
    final color = _colorArgb;

    if (_lastIsDark != isDark) {
      _lastIsDark = isDark;
      await _invoke(channel, 'setBrightness', {'isDark': isDark});
    }

    if (_lastColor != color) {
      _lastColor = color;
      await _invoke(channel, 'setColor', {'color': color});
    }
  }
}

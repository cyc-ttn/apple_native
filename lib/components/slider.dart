import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../channel/params.dart';
import '../utils/theme_helper.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/optional_method_call.dart';
import '../utils/platform_guard.dart';

/// Controller for a [CNSlider] allowing imperative changes to the native
/// NSSlider/UISlider instance.
class CNSliderController {
  MethodChannel? _channel;

  void _attach(MethodChannel channel) {
    _channel = channel;
  }

  void _detach() {
    _channel = null;
  }

  /// Sets the current slider [value]. When [animated] is true, animates to it.
  Future<void> setValue(double value, {bool animated = false}) async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod('setValue', {
      'value': value,
      'animated': animated,
    });
  }

  /// Sets the valid [min] and [max] range of the slider.
  Future<void> setRange({required double min, required double max}) async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod('setRange', {'min': min, 'max': max});
  }

  /// Enables or disables user interaction on the slider.
  Future<void> setEnabled(bool enabled) async {
    final channel = _channel;
    if (channel == null) return;
    await channel.invokeMethod('setEnabled', {'enabled': enabled});
  }
}

/// How a [CNSlider] draws its track and thumb.
enum CNSliderStyle {
  /// The standard slider, with a thumb.
  standard,

  /// No thumb: a thicker track that fills up to the value, as in media
  /// players (`UISlider.Style.thumbless`). `NSSlider` has no such style,
  /// so macOS keeps the thumb.
  thumbless,
}

/// The system slider, rendered by the host platform.
///
/// Embeds a `UISlider` / `NSSlider` through a platform view. Throws
/// [UnsupportedError] on any platform but iOS and macOS.
///
/// The track can show tick marks ([numberOfTicks] or [tickValues]), snap
/// to them ([allowsTickValuesOnly]) and fill from a [neutralValue]; iOS
/// also has a [CNSliderStyle.thumbless] [style].
///
/// On macOS the track takes [color] / [trackColor]; `NSSlider` has no thumb
/// colour and no colour for the unfilled track, so [thumbColor] and
/// [trackBackgroundColor] apply on iOS only.
class CNSlider extends StatefulWidget {
  /// Creates a native slider.
  const CNSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.enabled = true,
    this.controller,
    this.height = 44.0,
    this.color,
    this.thumbColor,
    this.trackColor,
    this.trackBackgroundColor,
    this.step,
    this.autoHideOnModal = true,
    this.semanticLabel,
    this.style = CNSliderStyle.standard,
    this.numberOfTicks,
    this.tickValues,
    this.allowsTickValuesOnly = true,
    this.neutralValue,
    this.onChangeStart,
    this.onChangeEnd,
    this.seekOnTap = false,
  }) : assert(
         numberOfTicks == null || tickValues == null,
         'Set numberOfTicks or tickValues, not both',
       ),
       assert(
         numberOfTicks == null || numberOfTicks > 1,
         'numberOfTicks needs at least the two ends of the track',
       );

  /// Current slider value.
  final double value;

  /// Minimum value.
  final double min;

  /// Maximum value.
  final double max;

  /// Whether the control is interactive.
  final bool enabled;

  /// Called when the user changes the value, once for each new value.
  ///
  /// A touch that ends where the slider already was doesn't call it again
  /// with the same value.
  final ValueChanged<double> onChanged;

  /// Called when the user starts changing the value, with the value before
  /// the change.
  final ValueChanged<double>? onChangeStart;

  /// Called when the user stops changing the value, with the final value.
  /// A media scrubber can seek here once instead of on every [onChanged].
  final ValueChanged<double>? onChangeEnd;

  /// Whether a tap on the track moves the value to the tapped point, as a
  /// media scrubber does (iOS).
  ///
  /// `UISlider` only follows a drag, which leaves a
  /// [CNSliderStyle.thumbless] slider without a way to pick a point. With
  /// this on, a tap sets the value (snapped to [step]) and calls
  /// [onChangeStart], [onChanged] and [onChangeEnd]. An `NSSlider` on macOS
  /// moves to the clicked point already.
  final bool seekOnTap;

  /// Optional controller to imperatively interact with the native view.
  final CNSliderController? controller;

  /// Visual height of the embedded platform view.
  final double height;

  /// General accent/tint color for the control. Null keeps the system
  /// accent.
  final Color? color;

  /// Explicit thumb color; if null, uses the native default.
  final Color? thumbColor;

  /// Explicit active track color.
  final Color? trackColor;

  /// Explicit inactive track color.
  final Color? trackBackgroundColor;

  /// Optional step interval for discrete values.
  final double? step;

  /// When true (default), destroys the native slider's PlatformView while a
  /// modal sheet is presented above this widget's host route. Prevents the
  /// iOS hybrid-composition z-order bleed (Issue #53) where the host-page
  /// PlatformView's pixels leak through a sheet that also contains a
  /// PlatformView (CN-widget). Requires `CNTabBarRouteObserver()` to be
  /// registered in the app's `navigatorObservers`. No effect on macOS.
  final bool autoHideOnModal;

  /// What VoiceOver reads for the slider.
  ///
  /// A native slider cannot borrow the text next to it the way a Flutter
  /// widget in `MergeSemantics` can, so without this VoiceOver announces it
  /// with no name. Pass the same text as its visible label, e.g. `'Volume'`.
  final String? semanticLabel;

  /// How the slider draws its track and thumb. [CNSliderStyle.thumbless]
  /// is iOS only; on macOS the slider keeps its thumb.
  final CNSliderStyle style;

  /// Draws this many evenly spaced tick marks along the track, the first at
  /// [min] and the last at [max] (`UISlider.TrackConfiguration
  /// (numberOfTicks:)` on iOS, `NSSlider` tick marks on macOS).
  ///
  /// UIKit draws no tick marks on a [CNSliderStyle.thumbless] slider.
  final int? numberOfTicks;

  /// Draws tick marks at these values, which need not be evenly spaced.
  /// Use this or [numberOfTicks], not both.
  ///
  /// On macOS, values evenly spaced from [min] to [max] are `NSSlider` tick
  /// marks; other values are drawn by the SwiftUI slider.
  final List<double>? tickValues;

  /// Whether the slider only settles on tick values. Like UIKit, defaults to
  /// true; it only applies when [numberOfTicks] or [tickValues] is set.
  final bool allowsTickValuesOnly;

  /// The value the filled part of the track starts from, so a slider from
  /// -10 to 10 can fill outward from 0. Null fills from [min].
  final double? neutralValue;

  @override
  State<CNSlider> createState() => _CNSliderState();
}

class _CNSliderState extends State<CNSlider> with ModalHideMixin<CNSlider> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;

  double? _lastValue;
  double? _lastMin;
  double? _lastMax;
  bool? _lastEnabled;
  String? _lastSemanticLabel;
  bool? _lastIsDark;
  int? _lastTint;
  int? _lastThumbTint;
  int? _lastTrackTint;
  int? _lastTrackBgTint;
  double? _lastStep;
  bool? _lastSeekOnTap;
  CNSliderStyle? _lastStyle;
  Map<String, Object>? _lastTrackConfiguration;
  bool get _isDark => ThemeHelper.isDark(context);

  bool get _hasTicks =>
      widget.numberOfTicks != null || widget.tickValues != null;

  /// The tick and neutral-value options sent to the native slider. Empty
  /// when none is used.
  Map<String, Object> get _trackConfiguration => <String, Object>{
    if (widget.numberOfTicks != null) 'numberOfTicks': widget.numberOfTicks!,
    if (widget.tickValues != null) 'tickValues': widget.tickValues!,
    if (_hasTicks) 'allowsTickValuesOnly': widget.allowsTickValuesOnly,
    if (widget.neutralValue != null) 'neutralValue': widget.neutralValue!,
  };

  /// Compares two [_trackConfiguration]s, `tickValues` by content, so a
  /// list rebuilt with the same values is not sent again.
  static bool _sameTrackConfiguration(
    Map<String, Object>? a,
    Map<String, Object> b,
  ) {
    if (a == null || a.length != b.length) return false;
    for (final entry in b.entries) {
      final old = a[entry.key];
      final same = old is List<double> && entry.value is List<double>
          ? listEquals(old, entry.value as List<double>)
          : old == entry.value;
      if (!same) return false;
    }
    return true;
  }

  CNSliderController? _internalController;

  CNSliderController get _controller =>
      widget.controller ?? (_internalController ??= CNSliderController());

  // Default colors:
  // - Track: use explicit trackColor, otherwise widget.color, otherwise
  //   keep the system accent.
  // - Thumb: only use explicit thumbColor; otherwise keep the native default.
  Color? get _effectiveTrackTint => widget.trackColor ?? widget.color;
  Color? get _effectiveThumbTint => widget.thumbColor;
  Color? get _effectiveTrackBgTint => widget.trackBackgroundColor;

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    _controller._detach();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CNSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPropsToNativeIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Theme may have changed
    _syncBrightnessIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    requireApplePlatform('CNSlider');

    const viewType = 'CupertinoNativeSlider';

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native UISlider to remove its PlatformView from the shared iOS
    // PlatformView container. Otherwise hybrid-composition z-order desyncs
    // with the sheet's PlatformView during drag, causing visual bleed.
    final hidden = maybeHiddenPlaceholder(
      height: widget.height,
      width: double.infinity,
    );
    if (hidden != null) return hidden;

    final creationParams = <String, dynamic>{
      'min': widget.min,
      'max': widget.max,
      'value': widget.value,
      'enabled': widget.enabled,
      if (widget.semanticLabel != null) 'semanticLabel': widget.semanticLabel,
      'isDark': _isDark,
      'style': encodeStyle(
        context,
        // Do not provide a general 'tint' so the thumb color remains default.
        trackTint: _effectiveTrackTint,
        thumbTint: _effectiveThumbTint,
        trackBackgroundTint: _effectiveTrackBgTint,
      ),
      if (widget.step != null) 'step': widget.step,
      if (widget.seekOnTap) 'seekOnTap': true,
      if (widget.style != CNSliderStyle.standard)
        'sliderStyle': widget.style.name,
      ..._trackConfiguration,
    };

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return wrapWithModalInteractionGuard(
        ClipRect(
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: UiKitView(
              viewType: viewType,
              creationParamsCodec: const StandardMessageCodec(),
              creationParams: creationParams,
              onPlatformViewCreated: _onPlatformViewCreated,
              // Forward horizontal drags and taps to the native slider so it
              // works correctly inside Flutter scroll views.
              gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                Factory<HorizontalDragGestureRecognizer>(
                  () => HorizontalDragGestureRecognizer(),
                ),
                Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
              },
            ),
          ),
        ),
      );
    }

    // macOS
    return ClipRect(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        // AppKitView is available on macOS to host NSView platform views.
        child: AppKitView(
          viewType: viewType,
          creationParamsCodec: const StandardMessageCodec(),
          creationParams: creationParams,
          onPlatformViewCreated: _onPlatformViewCreated,
          // Mirror iOS behavior: allow horizontal drag/tap gestures through.
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<HorizontalDragGestureRecognizer>(
              () => HorizontalDragGestureRecognizer(),
            ),
            Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
          },
        ),
      ),
    );
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('CupertinoNativeSlider_$id');
    _channel = channel;
    _controller._attach(channel);
    channel.setMethodCallHandler(_onMethodCall);
    _cacheCurrentProps();
    _syncBrightnessIfNeeded();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    final args = call.arguments as Map?;
    final value = (args?['value'] as num?)?.toDouble();
    if (value == null) return null;
    switch (call.method) {
      case 'valueChanged':
        // The native views skip a value Flutter already has; this covers a
        // value that crossed with a `setValue` on its way here (#137).
        if (value == _lastValue) return null;
        _lastValue = value;
        widget.onChanged(value);
      case 'changeStart':
        widget.onChangeStart?.call(value);
      case 'changeEnd':
        widget.onChangeEnd?.call(value);
    }
    return null;
  }

  void _cacheCurrentProps() {
    _lastValue = widget.value;
    _lastMin = widget.min;
    _lastMax = widget.max;
    _lastEnabled = widget.enabled;
    _lastSemanticLabel = widget.semanticLabel;
    _lastIsDark = _isDark;
    _lastTint = null; // Not using general tint to avoid coloring the thumb.
    _lastThumbTint = resolveColorToArgb(_effectiveThumbTint, context);
    _lastTrackTint = resolveColorToArgb(_effectiveTrackTint, context);
    _lastTrackBgTint = resolveColorToArgb(_effectiveTrackBgTint, context);
    _lastStep = widget.step;
    _lastSeekOnTap = widget.seekOnTap;
    _lastStyle = widget.style;
    _lastTrackConfiguration = _trackConfiguration;
  }

  Future<void> _syncPropsToNativeIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;

    // Resolve any context-dependent values before awaiting.
    final int? tint = null; // No general tint
    final int? thumb0 = resolveColorToArgb(_effectiveThumbTint, context);
    final int? track0 = resolveColorToArgb(_effectiveTrackTint, context);
    final int? trackBg0 = resolveColorToArgb(_effectiveTrackBgTint, context);

    if (_lastMin != widget.min || _lastMax != widget.max) {
      await channel.invokeMethod('setRange', {
        'min': widget.min,
        'max': widget.max,
      });
      _lastMin = widget.min;
      _lastMax = widget.max;
    }

    if (_lastEnabled != widget.enabled) {
      await channel.invokeMethod('setEnabled', {'enabled': widget.enabled});
      _lastEnabled = widget.enabled;
    }

    if (_lastSemanticLabel != widget.semanticLabel) {
      await channel.invokeOptionalMethod('setSemanticLabel', {
        'label': widget.semanticLabel,
      });
      _lastSemanticLabel = widget.semanticLabel;
    }

    final double clamped = widget.value
        .clamp(widget.min, widget.max)
        .toDouble();
    if (_lastValue != clamped) {
      await channel.invokeMethod('setValue', {
        'value': clamped,
        'animated': false,
      });
      _lastValue = clamped;
    }

    // Style updates (e.g., tint colors)
    final thumb = thumb0;
    final track = track0;
    final trackBg = trackBg0;
    final styleUpdate = <String, dynamic>{};
    if (_lastTint != tint && tint != null) {
      styleUpdate['tint'] = tint;
      _lastTint = tint;
    }
    if (_lastThumbTint != thumb && thumb != null) {
      styleUpdate['thumbTint'] = thumb;
      _lastThumbTint = thumb;
    }
    if (_lastTrackTint != track && track != null) {
      styleUpdate['trackTint'] = track;
      _lastTrackTint = track;
    }
    if (_lastTrackBgTint != trackBg && trackBg != null) {
      styleUpdate['trackBackgroundTint'] = trackBg;
      _lastTrackBgTint = trackBg;
    }
    if (styleUpdate.isNotEmpty) {
      await channel.invokeMethod('setStyle', styleUpdate);
    }

    if (_lastStep != widget.step && widget.step != null) {
      await channel.invokeMethod('setStep', {'step': widget.step});
      _lastStep = widget.step;
    }

    if (_lastSeekOnTap != widget.seekOnTap) {
      _lastSeekOnTap = widget.seekOnTap;
      await channel.invokeOptionalMethod('setSeekOnTap', {
        'seekOnTap': widget.seekOnTap,
      });
    }

    if (_lastStyle != widget.style) {
      _lastStyle = widget.style;
      await channel.invokeMethod('setSliderStyle', {
        'sliderStyle': widget.style.name,
      });
    }

    final trackConfig = _trackConfiguration;
    if (!_sameTrackConfiguration(_lastTrackConfiguration, trackConfig)) {
      _lastTrackConfiguration = trackConfig;
      // Sent whole, so removed options are cleared natively.
      await channel.invokeMethod('setTrackConfiguration', trackConfig);
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;
    // Resolve theme-dependent values before awaiting.
    final isDark = _isDark;
    final int? tint = null; // No general tint
    final int? thumb = resolveColorToArgb(_effectiveThumbTint, context);
    final int? track = resolveColorToArgb(_effectiveTrackTint, context);
    final int? trackBg = resolveColorToArgb(_effectiveTrackBgTint, context);

    if (_lastIsDark != isDark) {
      await channel.invokeMethod('setBrightness', {'isDark': isDark});
      _lastIsDark = isDark;
    }

    final styleUpdate = <String, dynamic>{};
    if (_lastTint != tint && tint != null) {
      styleUpdate['tint'] = tint;
      _lastTint = tint;
    }
    if (_lastThumbTint != thumb && thumb != null) {
      styleUpdate['thumbTint'] = thumb;
      _lastThumbTint = thumb;
    }
    if (_lastTrackTint != track && track != null) {
      styleUpdate['trackTint'] = track;
      _lastTrackTint = track;
    }
    if (_lastTrackBgTint != trackBg && trackBg != null) {
      styleUpdate['trackBackgroundTint'] = trackBg;
      _lastTrackBgTint = trackBg;
    }
    if (styleUpdate.isNotEmpty) {
      await channel.invokeMethod('setStyle', styleUpdate);
    }
  }
}

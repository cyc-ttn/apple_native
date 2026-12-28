import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../channel/params.dart';
import '../utils/theme_helper.dart';
import '../utils/modal_hide_mixin.dart';
import '../utils/platform_guard.dart';

/// The system stepper: a − / + control that changes a number by a fixed
/// [step].
///
/// On iOS this embeds the system stepper through a platform view, as a
/// SwiftUI `Stepper`: it draws the same control as `UIStepper`, which
/// ignores a tint and has no disabled look. On macOS it embeds an
/// `NSStepper` (the small up/down arrows that sit next to a text field).
/// Throws [UnsupportedError] on any platform but iOS and macOS.
///
/// The stepper shows no number of its own; put the value in a label next to
/// it, as iOS does:
///
/// ```dart
/// Row(
///   children: [
///     Text('Guests: ${guests.toInt()}'),
///     const Spacer(),
///     CNStepper(
///       value: guests,
///       min: 1,
///       max: 12,
///       semanticLabel: 'Guests',
///       onChanged: (v) => setState(() => guests = v),
///     ),
///   ],
/// )
/// ```
///
/// VoiceOver reads the stepper as one adjustable element, its
/// [semanticLabel] followed by the value ("Guests, 3"); swiping up or down
/// changes the value by [step].
class CNStepper extends StatefulWidget {
  /// Creates a native stepper.
  const CNStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.step = 1.0,
    this.wraps = false,
    this.autorepeat = true,
    this.enabled = true,
    this.color,
    this.autoHideOnModal = true,
    this.semanticLabel,
  }) : assert(min < max, 'CNStepper.min must be less than max'),
       assert(step > 0, 'CNStepper.step must be greater than 0');

  /// Current value. Values outside [min]..[max] are clamped.
  final double value;

  /// Called with the new value when the user taps − or +.
  final ValueChanged<double> onChanged;

  /// Lowest value. Must be less than [max]. Defaults to 0, as `UIStepper`.
  final double min;

  /// Highest value. Must be greater than [min]. Defaults to 100, as
  /// `UIStepper`.
  final double max;

  /// Amount one tap adds or subtracts. Must be greater than 0.
  final double step;

  /// When true, + at [max] goes to [min] and − at [min] goes to [max].
  /// When false (default), the button at the limit is disabled.
  final bool wraps;

  /// When true (default), holding − or + keeps changing the value while it
  /// is held. When false, each press changes it once.
  final bool autorepeat;

  /// Whether the control is interactive.
  final bool enabled;

  /// Tint of the stepper. Null keeps the system colours.
  ///
  /// On iOS it colours the − and + symbols and gives the capsule a light
  /// wash of the colour. `NSStepper` has no tint, so it is ignored on macOS.
  final Color? color;

  /// When true (default), destroys the native stepper's PlatformView while a
  /// modal sheet is presented above this widget's host route. Prevents the
  /// iOS hybrid-composition z-order bleed (Issue #53) where the host-page
  /// PlatformView's pixels leak through a sheet that also contains a
  /// PlatformView (CN-widget). Requires `CNTabBarRouteObserver()` to be
  /// registered in the app's `navigatorObservers`. No effect on macOS.
  final bool autoHideOnModal;

  /// What VoiceOver reads for the stepper, before its value.
  ///
  /// A native stepper cannot borrow the text next to it the way a Flutter
  /// widget in `MergeSemantics` can, so without this VoiceOver announces only
  /// the number. Pass the same text as its visible label, e.g. `'Guests'`.
  final String? semanticLabel;

  @override
  State<CNStepper> createState() => _CNStepperState();
}

/// Size of the box the iOS stepper (about 92 x 32) sits in, in logical
/// pixels.
const Size _kIOSStepperSize = Size(94, 32);

/// Size of the box an `NSStepper` is centred in on macOS.
const Size _kMacOSStepperSize = Size(24, 28);

class _CNStepperState extends State<CNStepper> with ModalHideMixin<CNStepper> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;

  double? _lastValue;
  double? _lastMin;
  double? _lastMax;
  double? _lastStep;
  bool? _lastWraps;
  bool? _lastAutorepeat;
  bool? _lastEnabled;
  String? _lastSemanticLabel;
  bool? _lastIsDark;
  int? _lastTint;
  bool get _isDark => ThemeHelper.isDark(context);

  double get _clampedValue =>
      widget.value.clamp(widget.min, widget.max).toDouble();

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CNStepper oldWidget) {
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
    requireApplePlatform('CNStepper');

    const viewType = 'CupertinoNativeStepper';
    // Platform views expand to the biggest size in unconstrained axes, so a
    // stepper in a Row would try to grow to Infinity. The native stepper has
    // a fixed size; give the view that size.
    final size = defaultTargetPlatform == TargetPlatform.macOS
        ? _kMacOSStepperSize
        : _kIOSStepperSize;

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native stepper to remove its PlatformView from the shared iOS
    // PlatformView container.
    final hidden = maybeHiddenPlaceholder(
      height: size.height,
      width: size.width,
    );
    if (hidden != null) return hidden;

    final creationParams = <String, dynamic>{
      'value': _clampedValue,
      'min': widget.min,
      'max': widget.max,
      'step': widget.step,
      'wraps': widget.wraps,
      'autorepeat': widget.autorepeat,
      'enabled': widget.enabled,
      if (widget.semanticLabel != null) 'semanticLabel': widget.semanticLabel,
      'isDark': _isDark,
      'style': encodeStyle(context, tint: widget.color),
    };

    // Taps only: a stepper has no drag, and claiming horizontal drags would
    // stop a surrounding horizontal scroll view.
    final gestureRecognizers = <Factory<OneSequenceGestureRecognizer>>{
      Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
      // Press-and-hold autorepeat needs the touch to stay with the stepper.
      Factory<LongPressGestureRecognizer>(() => LongPressGestureRecognizer()),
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
    final channel = MethodChannel('CupertinoNativeStepper_$id');
    _channel = channel;
    channel.setMethodCallHandler(_onMethodCall);
    _cacheCurrentProps();
    _syncBrightnessIfNeeded();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'valueChanged') {
      final args = call.arguments as Map?;
      final value = (args?['value'] as num?)?.toDouble();
      if (value != null) {
        // Remember it first, so the rebuild the parent does in onChanged
        // does not send the same value back.
        _lastValue = value;
        widget.onChanged(value);
      }
    }
    return null;
  }

  void _cacheCurrentProps() {
    _lastValue = _clampedValue;
    _lastMin = widget.min;
    _lastMax = widget.max;
    _lastStep = widget.step;
    _lastWraps = widget.wraps;
    _lastAutorepeat = widget.autorepeat;
    _lastEnabled = widget.enabled;
    _lastSemanticLabel = widget.semanticLabel;
    _lastIsDark = _isDark;
    _lastTint = resolveColorToArgb(widget.color, context);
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

    final int? tint = resolveColorToArgb(widget.color, context);
    final double value = _clampedValue;

    // The range goes first, so the value is not clamped to the old one.
    if (_lastMin != widget.min || _lastMax != widget.max) {
      _lastMin = widget.min;
      _lastMax = widget.max;
      await _invoke(channel, 'setRange', {
        'min': widget.min,
        'max': widget.max,
      });
    }

    if (_lastStep != widget.step) {
      _lastStep = widget.step;
      await _invoke(channel, 'setStep', {'step': widget.step});
    }

    if (_lastWraps != widget.wraps || _lastAutorepeat != widget.autorepeat) {
      _lastWraps = widget.wraps;
      _lastAutorepeat = widget.autorepeat;
      await _invoke(channel, 'setOptions', {
        'wraps': widget.wraps,
        'autorepeat': widget.autorepeat,
      });
    }

    if (_lastValue != value) {
      _lastValue = value;
      await _invoke(channel, 'setValue', {'value': value});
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

    // A null tint restores the system colour.
    if (_lastTint != tint) {
      _lastTint = tint;
      await _invoke(channel, 'setStyle', {'tint': tint});
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;
    final isDark = _isDark;
    final int? tint = resolveColorToArgb(widget.color, context);

    if (_lastIsDark != isDark) {
      _lastIsDark = isDark;
      await _invoke(channel, 'setBrightness', {'isDark': isDark});
    }

    if (_lastTint != tint) {
      _lastTint = tint;
      await _invoke(channel, 'setStyle', {'tint': tint});
    }
  }
}

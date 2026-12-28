import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../channel/params.dart';
import '../utils/platform_guard.dart';
import '../utils/theme_helper.dart';
import '../utils/modal_hide_mixin.dart';

/// What a [CNDatePicker] lets the user pick.
enum CNDatePickerMode {
  /// A calendar day. The time of day of [CNDatePicker.value] is kept.
  date,

  /// A time of day, in hours and minutes. The day of [CNDatePicker.value] is
  /// kept.
  time,

  /// A day and a time of day.
  dateAndTime,

  /// A month and a year, with no day.
  ///
  /// `UIDatePicker` supports this mode only as wheels, so a picker in this
  /// mode is always shown as [CNDatePickerStyle.wheels], whatever its
  /// [CNDatePicker.style]. On macOS it shows the month and year fields of
  /// `NSDatePicker`. [CNDatePicker.onChanged] gets the first day of the
  /// chosen month at midnight.
  yearAndMonth,
}

/// How a [CNDatePicker] is drawn.
///
/// On iOS these are the `UIDatePickerStyle` values. macOS has no wheels and
/// no compact pill; there each style is the `NSDatePicker` style closest to
/// it: [compact] the text field, which opens a calendar when a date field is
/// clicked, as the pill opens its popover; [wheels] the text field and
/// stepper, whose arrows step the selected field as a wheel does; [inline]
/// the clock and calendar.
enum CNDatePickerStyle {
  /// Lets the platform choose. For every [CNDatePickerMode] but
  /// [CNDatePickerMode.yearAndMonth] this is [compact], as it is in UIKit.
  automatic,

  /// A pill showing the value, which opens the picker in a popover when
  /// tapped.
  compact,

  /// A calendar shown in place, with a time row below it in
  /// [CNDatePickerMode.dateAndTime]. It fills the width it is given, and its
  /// height follows that width (354 points at 362 wide on iOS 27).
  inline,

  /// Spinning wheels, 216 points tall.
  wheels,
}

/// The system date and time picker, rendered by the host platform.
///
/// Embeds a `UIDatePicker` on iOS and an `NSDatePicker` on macOS through a
/// platform view. Throws [UnsupportedError] on any other platform.
///
/// ## Time zones
///
/// The picker shows and edits the wall-clock fields of [value] in the zone of
/// [value]: a local [DateTime] in the device's time zone, a UTC one
/// (`DateTime.utc`) in UTC. [onChanged] returns a [DateTime] in that same
/// zone, so `DateTime.utc(2026, 11, 3)` shows November 3 everywhere and
/// stays UTC. [minimumDate] and [maximumDate] are compared as instants,
/// whatever their zone.
///
/// ## Size
///
/// The compact pill and the wheels have the size the platform gives them;
/// the pill's width follows the value. An inline calendar fills the width it
/// is given, and its height follows that width; should a UIKit version
/// change it with the shown month's week rows, that is followed too. The
/// native view reports its size and this widget takes it, so the picker can
/// go in a [Row] or a [Column] without a fixed size. A compact picker in a box wider than its
/// pill, such as a [ListView] row, sits at the start of it.
class CNDatePicker extends StatefulWidget {
  /// Creates a native date picker.
  const CNDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.mode = CNDatePickerMode.date,
    this.style = CNDatePickerStyle.automatic,
    this.minimumDate,
    this.maximumDate,
    this.minuteInterval = 1,
    this.tint,
    this.enabled = true,
    this.locale,
    this.semanticLabel,
    this.autoHideOnModal = true,
  }) : assert(
         minuteInterval >= 1 &&
             minuteInterval <= 30 &&
             60 % minuteInterval == 0,
         'minuteInterval must be between 1 and 30 and divide 60',
       );

  /// The selected date and time.
  ///
  /// Its zone decides the zone the picker works in; see the class
  /// documentation.
  final DateTime value;

  /// Called when the user changes the value, with the new value in the zone
  /// of [value].
  ///
  /// In [CNDatePickerMode.date] the time of day of [value] is kept, in
  /// [CNDatePickerMode.time] its day; seconds are cleared in the modes that
  /// show a time.
  final ValueChanged<DateTime> onChanged;

  /// What the picker lets the user pick.
  final CNDatePickerMode mode;

  /// How the picker is drawn.
  ///
  /// [CNDatePickerMode.yearAndMonth] is always drawn as
  /// [CNDatePickerStyle.wheels].
  final CNDatePickerStyle style;

  /// The earliest value the user can pick, or null for no limit.
  ///
  /// In [CNDatePickerMode.time], use a limit on the same day as [value], as
  /// `UIDatePicker` does.
  final DateTime? minimumDate;

  /// The latest value the user can pick, or null for no limit.
  final DateTime? maximumDate;

  /// The step of the minute wheel or field, from 1 to 30. It must divide 60.
  ///
  /// macOS has no minute step; there the value is rounded to it after each
  /// change.
  final int minuteInterval;

  /// Accent color of the picker: the selected day, the open pill and the
  /// calendar's arrows. Null keeps the system accent color.
  ///
  /// `NSDatePicker` has no accent of its own; on macOS it follows the
  /// system accent color.
  final Color? tint;

  /// Whether the user can change the value.
  final bool enabled;

  /// The locale the native picker formats in: month names, the order of the
  /// fields, and 12- or 24-hour time.
  ///
  /// Null (the default) follows the device, as a native picker does. Pass
  /// `Localizations.localeOf(context)` to follow the app's locale instead.
  final Locale? locale;

  /// What VoiceOver reads for the picker.
  ///
  /// The native picker reads its value by itself, but not what it is for.
  /// Pass the same text as its visible label, e.g. `'Birthday'`.
  final String? semanticLabel;

  /// When true (default), destroys the native picker's PlatformView while a
  /// modal sheet is presented above this widget's host route. Prevents the
  /// iOS hybrid-composition z-order bleed (Issue #53) where the host-page
  /// PlatformView's pixels leak through a sheet that also contains a
  /// PlatformView (CN-widget). Requires `CNTabBarRouteObserver()` to be
  /// registered in the app's `navigatorObservers`. No effect on macOS.
  final bool autoHideOnModal;

  @override
  State<CNDatePicker> createState() => _CNDatePickerState();
}

class _CNDatePickerState extends State<CNDatePicker>
    with ModalHideMixin<CNDatePicker> {
  @override
  bool get autoHideOnModal => widget.autoHideOnModal;

  @override
  MethodChannel? get platformViewChannel => _channel;

  MethodChannel? _channel;

  int? _lastValueMs;
  bool? _lastUtc;
  CNDatePickerMode? _lastMode;
  int? _lastMinimumMs;
  int? _lastMaximumMs;
  int? _lastMinuteInterval;
  bool? _lastEnabled;
  String? _lastSemanticLabel;
  String? _lastLocale;
  bool? _lastIsDark;
  int? _lastTint;
  bool get _isDark => ThemeHelper.isDark(context);

  /// The size the native view reported for itself, or null before it has.
  Size? _nativeSize;

  Color? get _effectiveTint => widget.tint;

  bool get _utc => widget.value.isUtc;

  String? get _localeTag => widget.locale?.toLanguageTag();

  CNDatePickerStyle get _effectiveStyle => _styleOf(widget);

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CNDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleOf(oldWidget) != _effectiveStyle) {
      // A new style is a new platform view (see the key in build), created
      // with the current values and measuring itself again. The old view
      // gets no more calls, and its last size reports are not listened to.
      _nativeSize = null;
      _channel?.setMethodCallHandler(null);
      _channel = null;
    }
    _syncPropsToNativeIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  /// The style [w] is drawn in: `automatic` resolved the way UIKit resolves
  /// it, and year-and-month forced to wheels, the only style UIKit allows
  /// for it.
  CNDatePickerStyle _styleOf(CNDatePicker w) {
    if (w.mode == CNDatePickerMode.yearAndMonth) {
      return CNDatePickerStyle.wheels;
    }
    if (w.style == CNDatePickerStyle.automatic) {
      return CNDatePickerStyle.compact;
    }
    return w.style;
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.minimumDate == null ||
          widget.maximumDate == null ||
          !widget.minimumDate!.isAfter(widget.maximumDate!),
      'minimumDate must not be after maximumDate',
    );

    requireApplePlatform('CNDatePicker');

    const viewType = 'CupertinoNativeDatePicker';
    final style = _effectiveStyle;

    // Issue #53 fix: when a modal is presented above our host route, destroy
    // the native UIDatePicker to remove its PlatformView from the shared iOS
    // PlatformView container. Otherwise hybrid-composition z-order desyncs
    // with the sheet's PlatformView during drag, causing visual bleed.
    final hidden = maybeHiddenPlaceholder(
      height: _nativeHeight(style),
      width: style == CNDatePickerStyle.compact
          ? _nativeWidth(style)
          : double.infinity,
    );
    if (hidden != null) return _sizeNative(style, hidden);

    final creationParams = <String, dynamic>{
      'value': widget.value.millisecondsSinceEpoch,
      'utc': _utc,
      'mode': widget.mode.name,
      'pickerStyle': style.name,
      if (widget.minimumDate != null)
        'minimumDate': widget.minimumDate!.millisecondsSinceEpoch,
      if (widget.maximumDate != null)
        'maximumDate': widget.maximumDate!.millisecondsSinceEpoch,
      'minuteInterval': widget.minuteInterval,
      'enabled': widget.enabled,
      if (_localeTag != null) 'locale': _localeTag,
      if (widget.semanticLabel != null) 'semanticLabel': widget.semanticLabel,
      'isDark': _isDark,
      'style': encodeStyle(context, tint: _effectiveTint),
    };

    // Which drags reach the native picker: the wheels spin vertically, the
    // inline calendar pages sideways, and the compact pill only needs taps.
    final gestures = <Factory<OneSequenceGestureRecognizer>>{
      Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
      if (style == CNDatePickerStyle.wheels)
        Factory<VerticalDragGestureRecognizer>(
          () => VerticalDragGestureRecognizer(),
        ),
      if (style == CNDatePickerStyle.inline)
        Factory<HorizontalDragGestureRecognizer>(
          () => HorizontalDragGestureRecognizer(),
        ),
    };

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return wrapWithModalInteractionGuard(
        _sizeNative(
          style,
          ClipRect(
            child: UiKitView(
              // The style decides how the native view lays the picker out,
              // so a new style is a new view.
              key: ValueKey<CNDatePickerStyle>(style),
              viewType: viewType,
              creationParamsCodec: const StandardMessageCodec(),
              creationParams: creationParams,
              onPlatformViewCreated: _onPlatformViewCreated,
              gestureRecognizers: gestures,
            ),
          ),
        ),
      );
    }

    // macOS
    return _sizeNative(
      style,
      ClipRect(
        child: AppKitView(
          key: ValueKey<CNDatePickerStyle>(style),
          viewType: viewType,
          creationParamsCodec: const StandardMessageCodec(),
          creationParams: creationParams,
          onPlatformViewCreated: _onPlatformViewCreated,
          gestureRecognizers: gestures,
        ),
      ),
    );
  }

  /// Width of the native view until it reports its own. The estimates are
  /// what iOS 27 measures in English.
  double _nativeWidth(CNDatePickerStyle style) {
    final reported = _nativeSize?.width;
    if (reported != null && reported > 0) return reported;
    if (style != CNDatePickerStyle.compact) return 320;
    return switch (widget.mode) {
      CNDatePickerMode.time => 70,
      CNDatePickerMode.dateAndTime => 188,
      _ => 114,
    };
  }

  /// Height of the native view until it reports its own.
  double _nativeHeight(CNDatePickerStyle style) {
    final reported = _nativeSize?.height;
    if (reported != null && reported > 0) return reported;
    return switch (style) {
      CNDatePickerStyle.wheels => 216,
      CNDatePickerStyle.inline =>
        widget.mode == CNDatePickerMode.dateAndTime ? 464 : 354,
      _ => 36,
    };
  }

  /// Gives the platform view a finite size.
  ///
  /// Platform views expand to the biggest size in unconstrained axes, so in a
  /// Row the width could be Infinity. The pill gets the width the native view
  /// reported; wheels and calendars fill the width they are given, or the
  /// reported one where it is unbounded.
  Widget _sizeNative(CNDatePickerStyle style, Widget child) {
    final height = _nativeHeight(style);
    if (style == CNDatePickerStyle.compact) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox(
          width: _nativeWidth(style),
          height: height,
          child: child,
        ),
      );
    }
    return LimitedBox(
      maxWidth: _nativeWidth(style),
      child: SizedBox(width: double.infinity, height: height, child: child),
    );
  }

  void _onPlatformViewCreated(int id) {
    final channel = MethodChannel('CupertinoNativeDatePicker_$id');
    _channel = channel;
    channel.setMethodCallHandler(_onMethodCall);
    _cacheCurrentProps();
    _syncBrightnessIfNeeded();
    // The native view may have laid out before this handler was set, and its
    // first `sizeChanged` is then lost; ask once.
    _requestIntrinsicSize();
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    final args = call.arguments as Map?;
    switch (call.method) {
      case 'valueChanged':
        final ms = (args?['value'] as num?)?.toInt();
        if (ms == null) return null;
        final picked = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: _utc);
        final value = _merge(picked, widget.mode);
        _lastValueMs = value.millisecondsSinceEpoch;
        _lastUtc = value.isUtc;
        widget.onChanged(value);
      case 'sizeChanged':
        _applyNativeSize(args);
    }
    return null;
  }

  Future<void> _requestIntrinsicSize() async {
    final channel = _channel;
    if (channel == null) return;
    try {
      _applyNativeSize(await channel.invokeMethod<Map>('getIntrinsicSize'));
    } catch (_) {
      // The native view is gone; a new one reports its own size.
    }
  }

  void _applyNativeSize(Map? args) {
    final w = (args?['width'] as num?)?.toDouble();
    final h = (args?['height'] as num?)?.toDouble();
    if (w == null || h == null || w <= 0 || h <= 0 || !mounted) return;
    final size = Size(w, h);
    if (size == _nativeSize) return;
    setState(() => _nativeSize = size);
  }

  void _cacheCurrentProps() {
    _lastValueMs = widget.value.millisecondsSinceEpoch;
    _lastUtc = _utc;
    _lastMode = widget.mode;
    _lastMinimumMs = widget.minimumDate?.millisecondsSinceEpoch;
    _lastMaximumMs = widget.maximumDate?.millisecondsSinceEpoch;
    _lastMinuteInterval = widget.minuteInterval;
    _lastEnabled = widget.enabled;
    _lastSemanticLabel = widget.semanticLabel;
    _lastLocale = _localeTag;
    _lastIsDark = _isDark;
    _lastTint = resolveColorToArgb(_effectiveTint, context);
  }

  Future<void> _syncPropsToNativeIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;

    // Resolve context-dependent values before awaiting.
    final int? tint = resolveColorToArgb(_effectiveTint, context);
    final valueMs = widget.value.millisecondsSinceEpoch;
    final minimumMs = widget.minimumDate?.millisecondsSinceEpoch;
    final maximumMs = widget.maximumDate?.millisecondsSinceEpoch;

    try {
      if (_lastEnabled != widget.enabled) {
        await channel.invokeMethod('setEnabled', {'enabled': widget.enabled});
        _lastEnabled = widget.enabled;
      }

      if (_lastSemanticLabel != widget.semanticLabel) {
        await channel.invokeMethod('setSemanticLabel', {
          'label': widget.semanticLabel,
        });
        _lastSemanticLabel = widget.semanticLabel;
      }

      if (_lastLocale != _localeTag) {
        await channel.invokeMethod('setLocale', {'locale': _localeTag});
        _lastLocale = _localeTag;
      }

      if (_lastMode != widget.mode) {
        await channel.invokeMethod('setMode', {'mode': widget.mode.name});
        _lastMode = widget.mode;
      }

      if (_lastMinuteInterval != widget.minuteInterval) {
        await channel.invokeMethod('setMinuteInterval', {
          'minuteInterval': widget.minuteInterval,
        });
        _lastMinuteInterval = widget.minuteInterval;
      }

      // The range goes before the value, so that a value inside the new
      // range is not clamped to the old one.
      if (_lastMinimumMs != minimumMs || _lastMaximumMs != maximumMs) {
        await channel.invokeMethod('setRange', {
          'minimumDate': minimumMs,
          'maximumDate': maximumMs,
        });
        _lastMinimumMs = minimumMs;
        _lastMaximumMs = maximumMs;
      }

      if (_lastValueMs != valueMs || _lastUtc != _utc) {
        await channel.invokeMethod('setValue', {
          'value': valueMs,
          'utc': _utc,
          'animated': true,
        });
        _lastValueMs = valueMs;
        _lastUtc = _utc;
      }

      // Style updates (e.g., tint color)
      if (_lastTint != tint && tint != null) {
        await channel.invokeMethod('setStyle', {'tint': tint});
        _lastTint = tint;
      }
    } catch (_) {
      // The native view is gone, e.g. hidden under a sheet; it is created
      // again with the current values.
    }
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final channel = _channel;
    if (channel == null) return;
    final isDark = _isDark;
    final int? tint = resolveColorToArgb(_effectiveTint, context);

    try {
      if (_lastIsDark != isDark) {
        await channel.invokeMethod('setBrightness', {'isDark': isDark});
        _lastIsDark = isDark;
      }

      if (_lastTint != tint && tint != null) {
        await channel.invokeMethod('setStyle', {'tint': tint});
        _lastTint = tint;
      }
    } catch (_) {
      // The native view is gone, e.g. hidden under a sheet; it is created
      // again with the current brightness.
    }
  }

  // MARK: - Values

  /// Builds a [DateTime] in the picker's zone.
  DateTime _make(
    int year,
    int month, [
    int day = 1,
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
    int microsecond = 0,
  ]) => _utc
      ? DateTime.utc(
          year,
          month,
          day,
          hour,
          minute,
          second,
          millisecond,
          microsecond,
        )
      : DateTime(
          year,
          month,
          day,
          hour,
          minute,
          second,
          millisecond,
          microsecond,
        );

  /// [d] in the picker's zone.
  DateTime _zoned(DateTime d) => _utc ? d.toUtc() : d.toLocal();

  /// Joins what the user [picked] in [mode] with the parts of the current
  /// value the mode does not show, and keeps the result inside the limits.
  DateTime _merge(DateTime picked, CNDatePickerMode mode) {
    final p = _zoned(picked);
    final c = _zoned(widget.value);
    final merged = switch (mode) {
      CNDatePickerMode.date => _make(
        p.year,
        p.month,
        p.day,
        c.hour,
        c.minute,
        c.second,
        c.millisecond,
        c.microsecond,
      ),
      CNDatePickerMode.time => _make(c.year, c.month, c.day, p.hour, p.minute),
      CNDatePickerMode.dateAndTime => _make(
        p.year,
        p.month,
        p.day,
        p.hour,
        p.minute,
      ),
      CNDatePickerMode.yearAndMonth => _make(p.year, p.month),
    };
    return _clamp(merged);
  }

  DateTime _clamp(DateTime d) {
    final min = widget.minimumDate;
    final max = widget.maximumDate;
    if (min != null && d.isBefore(min)) return _zoned(min);
    if (max != null && d.isAfter(max)) return _zoned(max);
    return d;
  }
}

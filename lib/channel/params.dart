import 'package:flutter/widgets.dart';

/// Converts a [Color] to ARGB int (0xAARRGGBB). Private helper.
int? _argbFromColor(Color? color) {
  if (color == null) return null;
  // Use component accessors recommended by lints (.a/.r/.g/.b as doubles 0..1)
  final a = (color.a * 255.0).round() & 0xff;
  final r = (color.r * 255.0).round() & 0xff;
  final g = (color.g * 255.0).round() & 0xff;
  final b = (color.b * 255.0).round() & 0xff;
  return (a << 24) | (r << 16) | (g << 8) | b;
}

/// Converts [color] to an ARGB int for a native view, or null when there is
/// none: the native view then keeps its system colour.
int? resolveColorToArgb(Color? color, BuildContext context) {
  return _argbFromColor(color);
}

/// Creates a unified style map for platform views.
/// Keys (all ARGB ints):
/// - tint: general accent color
/// - thumbTint: slider/switch thumb color
/// - trackTint: active track color
/// - trackBackgroundTint: inactive track color
Map<String, dynamic> encodeStyle(
  BuildContext context, {
  Color? tint,
  Color? thumbTint,
  Color? trackTint,
  Color? trackBackgroundTint,
}) {
  final style = <String, dynamic>{};
  final tintInt = resolveColorToArgb(tint, context);
  final thumbInt = resolveColorToArgb(thumbTint, context);
  final trackInt = resolveColorToArgb(trackTint, context);
  final trackBgInt = resolveColorToArgb(trackBackgroundTint, context);
  if (tintInt != null) style['tint'] = tintInt;
  if (thumbInt != null) style['thumbTint'] = thumbInt;
  if (trackInt != null) style['trackTint'] = trackInt;
  if (trackBgInt != null) style['trackBackgroundTint'] = trackBgInt;
  return style;
}

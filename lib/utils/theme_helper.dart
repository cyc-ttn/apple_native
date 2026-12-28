import 'package:flutter/widgets.dart';

/// Reads the appearance native views should be drawn in.
///
/// This package has no theme of its own and reads none from the app: native
/// controls follow the system appearance, and a colour reaches them only
/// when a component is given one. Leaving a tint unset keeps the system
/// accent colour.
///
/// To pin part of the app to light or dark, override
/// `MediaQueryData.platformBrightness` above it.
class ThemeHelper {
  /// The brightness native views are drawn in: the [MediaQuery]'s platform
  /// brightness, which is the system's unless the app overrides it.
  static Brightness getBrightness(BuildContext context) =>
      MediaQuery.platformBrightnessOf(context);

  /// Whether native views are drawn in dark mode.
  static bool isDark(BuildContext context) {
    return getBrightness(context) == Brightness.dark;
  }

  /// Whether the app pins dark mode, or null when it follows the system.
  ///
  /// For native windows, sheets and alerts, which follow the system on their
  /// own: they are told a brightness only when the app overrides
  /// `MediaQueryData.platformBrightness` to differ from the system's.
  static bool? themeIsDark(BuildContext context) {
    final brightness = getBrightness(context);
    final system = View.of(context).platformDispatcher.platformBrightness;
    return brightness == system ? null : brightness == Brightness.dark;
  }
}

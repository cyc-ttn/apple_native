/// Button style definitions for native controls.
///
/// This library provides [CNButtonStyle] enum with all available button
/// visual styles including Liquid Glass effects.
///
/// {@category Styles}
library;

/// Visual styles for [CNButton] and related controls.
enum CNButtonStyle {
  /// Minimal, text-only style.
  plain,

  /// Subtle gray background style.
  gray,

  /// Tinted/filled text style.
  tinted,

  /// Bordered button style.
  bordered,

  /// Prominent bordered (accent-colored) style.
  borderedProminent,

  /// Filled background style.
  filled,

  /// Liquid Glass effect.
  glass,

  /// More prominent glass effect.
  prominentGlass,

  /// Clear Liquid Glass: more transparent than [glass], for buttons over
  /// photos, video and other rich backgrounds (`UIButton.Configuration
  /// .clearGlass()`).
  ///
  /// With a `glassEffectUnionId` or `glassEffectId`, the SwiftUI path uses
  /// `Glass.clear`. On macOS without those IDs, AppKit has no clear glass
  /// bezel, so the button is a borderless button inside a clear
  /// `NSGlassEffectView`.
  clearGlass,

  /// Clear Liquid Glass tinted with the button's tint, the clear
  /// counterpart of [prominentGlass] (`UIButton.Configuration
  /// .prominentClearGlass()`).
  ///
  /// With a `glassEffectUnionId` or `glassEffectId`, the SwiftUI path uses
  /// `Glass.clear` tinted with the button's tint, since SwiftUI's prominent
  /// glass button style draws its own glass and cannot join a glass union.
  /// On both paths the label and icon are white, as on [prominentGlass]; an
  /// icon colour, or `CNButtonConfig.labelColor` without a glass ID,
  /// overrides it.
  /// On macOS without those IDs it is a borderless button inside a clear
  /// `NSGlassEffectView` tinted with the tint.
  prominentClearGlass,
}

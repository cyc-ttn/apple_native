# apple_native

Native iOS and macOS Liquid Glass controls for Flutter: tab bars, buttons,
menus, sheets and more. Each one is a real UIKit, SwiftUI or AppKit view, so the
glass, animations, menus and haptics are the system's own.

## Requirements

- Flutter 3.50 or later
- iOS 26 or macOS 26, as the app's minimum version
- Xcode 26 or later. The iPhone Duo's side tabs and hinge need Xcode 27.1 and
  iOS 27.1.

There are no fallbacks. On any other platform a component throws an
`UnsupportedError`, so an app that also runs on Android or the web has to choose
its own widget there. A few components exist on only one of iOS and macOS.

## Install

The package isn't on pub.dev. Add it from Git, at a fixed commit or tag:

```yaml
dependencies:
  apple_native:
    git:
      url: git@github.com:cyc-ttn/apple_native.git
      ref: <commit or tag>
```

## Use

```dart
import 'package:apple_native/apple_native.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(
  WidgetsApp(
    color: const Color(0xFF000000),
    // Keeps the glass below sheets and dialogs.
    navigatorObservers: [CNTabBarRouteObserver()],
    pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
        PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
    home: Center(
      child: CNButton(
        label: 'Get Started',
        config: const CNButtonConfig(style: CNButtonStyle.prominentGlass),
        onPressed: () {},
      ),
    ),
  ),
);
```

- **Observer:** register `CNTabBarRouteObserver` once, on the root navigator.
  Without it, glass can show through a sheet or dialog above it.
- **Light and dark:** components follow `MediaQuery.platformBrightness`. An app
  that is always dark has to override it, or the glass is drawn light.
- **iPhone Duo:** put a `CNFoldableScope` above the app to read the hinge and
  the side bar.

## Components

| For | Components |
|---|---|
| Tabs and navigation | `CNTabBar`, `CNTabBarNative`, `CNTabRail`, `CNTabScaffold`, `CNSidebar`, `CNToolbar` |
| Buttons and menus | `CNButton`, `CNGlassButtonGroup`, `CNPopupMenuButton`, `CNPopUpButton`, `CNContextMenu` |
| Input | `CNSlider`, `CNSwitch`, `CNStepper`, `CNSegmentedControl`, `CNDatePicker`, `CNColorWell`, `CNSearchBar`, `CNSearchScaffold` |
| Sheets and messages | `CNNativeSheet`, `CNAlert`, `CNActionSheet`, `CNPopover`, `CNToast` |
| Status | `CNProgressIndicator`, `CNGauge`, `CNPageControl` |
| Glass and symbols | `LiquidGlassContainer`, `CNGlassCard` (experimental), `CNFloatingIsland`, `CNScrollEdgeEffect`, `CNIcon` |
| iPhone Duo | `CNFoldable`, `CNFoldableScope` |

The [example app](example/README.md) has a page for each component. The
[original README](docs/upstream-readme.md) has longer guides; the note at its
top says what no longer applies.

## Known issues

- `setTabBarHidden` and `setTabSymbol` on `CNTabBarNative` are for iOS and do
  nothing on macOS. `test/macos_optional_methods_test.dart` doesn't allow for
  that yet, so it fails.

## Credits and licence

A fork of
[cupertino_native_better](https://github.com/gunumdogdu/cupertino_native_better)
2.7.0 by Emir Gunumdogdu, which is based on
[cupertino_native_plus](https://github.com/NarekManukyan/cupertino_native_plus)
by Narek Manukyan and
[cupertino_native](https://github.com/serverpod/cupertino_native) by Serverpod.

MIT, with Serverpod's parts under BSD 3-Clause. [LICENSE](LICENSE) has both.
